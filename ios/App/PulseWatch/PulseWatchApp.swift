import SwiftUI

@main
struct PulseWatchApp: App {
    @StateObject private var controller = Controller()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(controller)
                .environmentObject(controller.model)
                .environmentObject(controller.engine)
                .environmentObject(controller.workout)
                .environmentObject(controller.store)
                .tint(Theme.action)
        }
    }
}

/// Ties the timer to the cues, the Health workout and the subscription.
@MainActor
final class Controller: ObservableObject {
    let model = AppModel()
    let engine = Engine()
    let workout = WorkoutManager()
    let store = StoreModel()
    let cues = Cues()
    private var sync: WatchSync?
    @Published var paywall = false
    /// DEBUG screenshots: no Health workout, no authorization sheet
    private var demo = false

    init() {
        sync = WatchSync(model: model)
        engine.onCue = { [weak self] in self?.cues.play($0) }
        engine.onFinish = { [weak self] _, _ in
            self?.workout.end(save: true)
            self?.cues.finish()
        }
        #if DEBUG
        demoSetup()
        #endif
    }

    func start(_ mode: Mode) {
        if store.locked && !demo { paywall = true; return }
        let cfg = model.config(mode)
        Task {
            if !demo { await workout.requestAuthorization() }
            cues.voice = model.settings.voice
            cues.coach = model.coach
            cues.prepare()
            engine.halfway = model.settings.half
            engine.start(mode, cfg)
            if !demo { workout.start(mode) }
        }
    }

    func toggle() {
        engine.toggle()
        if engine.running { workout.resume() } else { workout.pause() }
    }

    /// Stopped before the end: kept in Health only after the first minute
    func stop() {
        let e = engine.stop()
        workout.end(save: e >= 60)
        cues.finish()
    }

    func close() { engine.close() }

    #if DEBUG
    /// Launch arguments for the App Store screenshots: -demo home|detail|run|amrap|paywall
    private func demoSetup() {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-demo"), i + 1 < args.count else { return }
        demo = true
        let what = args[i + 1]
        if what == "run" || what == "detail" {
            var c = ModeConfig.defaults(.tabata)
            c["prep"] = 3; c["work"] = 5; c["rest"] = 3; c["rounds"] = 2
            model.update(.tabata, c)
        }
        if what == "run" { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.start(.tabata) } }
        if what == "amrap" {
            var c = ModeConfig.defaults(.amrap)
            c["prep"] = 0; c["dur"] = 60
            model.update(.amrap, c)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self.start(.amrap)
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self.engine.tap(); self.engine.tap() }
            }
        }
        if what == "paywall" {
            store.demoLocked()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.paywall = true }
        }
    }
    var demoScreen: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-demo"), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
    #endif
}

struct RootView: View {
    @EnvironmentObject var controller: Controller
    @EnvironmentObject var engine: Engine
    @State private var path: [Mode] = []

    var body: some View {
        Group {
            if engine.active {
                if engine.summary != nil { SummaryView() } else { RunView() }
            } else {
                NavigationStack(path: $path) {
                    HomeView(path: $path)
                        .navigationDestination(for: Mode.self) { DetailView(mode: $0) }
                }
            }
        }
        .sheet(isPresented: $controller.paywall) { PaywallView() }
        .onAppear {
            #if DEBUG
            if controller.demoScreen == "detail" { path = [.tabata] }
            #endif
        }
    }
}
