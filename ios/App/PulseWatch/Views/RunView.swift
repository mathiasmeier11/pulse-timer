import SwiftUI
import WatchKit

/// The workout screen: phase, big remaining time, round, heart rate, progress ring, controls.
/// Always On: a simpler, dimmed view refreshed once a second.
struct RunView: View {
    @EnvironmentObject var controller: Controller
    @EnvironmentObject var engine: Engine
    @EnvironmentObject var workout: WorkoutManager
    @Environment(\.isLuminanceReduced) private var reduced
    @State private var confirmStop = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: reduced ? 1 : 0.1)) { ctx in
            if let d = engine.display(at: ctx.date) {
                if reduced { dimmed(d) } else { full(d) }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .confirmationDialog(L("stopQ"), isPresented: $confirmStop, titleVisibility: .visible) {
            Button(L("stopBtn"), role: .destructive) { controller.stop() }
            Button(L("cont"), role: .cancel) {}
        }
    }

    // MARK: full view

    private func full(_ d: Display) -> some View {
        let color = Theme.color(d.seg.k)
        let (a, b) = info(d.seg)
        return VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(d.seg.lbl.uppercased()).font(.system(.footnote, design: .rounded).weight(.heavy))
                    .foregroundStyle(color).lineLimit(2).minimumScaleFactor(0.7)
                Spacer(minLength: 4)
                heart
            }
            if d.seg.tap { tapBody(d, color) } else { ring(d, color, a, b) }
            controls(d)
        }
        .padding(.horizontal, 4)
        .background(color.opacity(engine.running ? 0.12 : 0.05).ignoresSafeArea())
    }

    private func ring(_ d: Display, _ color: Color, _ a: String, _ b: String) -> some View {
        ZStack {
            Circle().stroke(Theme.line, lineWidth: 7)
            Circle().trim(from: 0, to: d.progress)
                .stroke(color, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text(d.main)
                    .font(.system(size: d.main.count > 5 ? 34 : 48, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(d.countdown ? color : .white)
                    .minimumScaleFactor(0.5).lineLimit(1)
                Text(a).font(.caption2.weight(.semibold)).lineLimit(1)
                if !b.isEmpty { Text(b).font(.caption2).foregroundStyle(Theme.muted).lineLimit(1) }
            }
            .padding(.horizontal, 14)
        }
        .frame(maxHeight: .infinity)
        .opacity(engine.running ? 1 : 0.5)
    }

    /// AMRAP and For Time: the time on top, a big +1 for every round
    private func tapBody(_ d: Display, _ color: Color) -> some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(d.main).font(.system(size: 30, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(d.countdown ? color : .white)
                Spacer()
                Text("\(engine.taps.count)").font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(color)
            }
            if d.seg.k == .work {
                Button { engine.tap(); WKHaptics.tap() } label: {
                    Text("+1").font(.system(size: 40, weight: .heavy, design: .rounded))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .buttonStyle(.plain)
                .background(RoundedRectangle(cornerRadius: 18).fill(color))
                .foregroundStyle(.white)
                .disabled(!engine.running)
            } else {
                Text(info(d.seg).0).font(.footnote).frame(maxHeight: .infinity)
            }
        }
        .frame(maxHeight: .infinity)
    }

    private func controls(_ d: Display) -> some View {
        HStack(spacing: 6) {
            Button { confirmStop = true } label: { Image(systemName: "xmark") }
                .tint(Theme.muted)
            Button { controller.toggle() } label: { Image(systemName: engine.running ? "pause.fill" : "play.fill") }
                .tint(Theme.work)
            if d.seg.fin {
                Button { engine.finishNow() } label: { Text(L("finBtn")).font(.footnote.weight(.bold)) }
                    .tint(Theme.rest)
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.mini)
        .frame(height: 30)
    }

    private var heart: some View {
        HStack(spacing: 2) {
            Image(systemName: "heart.fill").foregroundStyle(Theme.work).font(.caption2)
            Text(workout.heartRate > 0 ? "\(Int(workout.heartRate))" : "--").font(.footnote.monospacedDigit())
            if workout.calories > 0 {
                Text("· \(Int(workout.calories)) kcal").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
            }
        }
    }

    // MARK: Always On

    private func dimmed(_ d: Display) -> some View {
        let color = Theme.color(d.seg.k)
        return VStack(spacing: 6) {
            Text(d.seg.lbl.uppercased()).font(.system(.footnote, design: .rounded).weight(.heavy)).foregroundStyle(color.opacity(0.7))
            Text(d.main)
                .font(.system(size: 50, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(.white.opacity(0.75))
            Text(info(d.seg).0).font(.caption2).foregroundStyle(Theme.muted)
            heart.opacity(0.7)
        }
    }
}

enum WKHaptics {
    static func tap() { WKInterfaceDevice.current().play(.click) }
}
