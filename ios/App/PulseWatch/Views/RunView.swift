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
        let track = stepTrack(engine.segs, d.index)
        return VStack(spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(d.seg.lbl).font(.system(.headline, design: .rounded).weight(.bold))
                    .lineLimit(2).minimumScaleFactor(0.7)
                Spacer(minLength: 4)
                heart
            }
            if let track { StepLine(track: track, color: color) }
            if d.seg.tap { tapBody(d, color) } else { ring(d, color, track == nil || d.seg.cust ? a : b, track == nil ? b : "") }   // the line already says which step
            controls(d)
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 8)
        .ignoresSafeArea(edges: .bottom)
        .background { Theme.phaseBackground(d.seg.k).ignoresSafeArea().opacity(engine.running ? 1 : 0.5) }
    }

    private func ring(_ d: Display, _ color: Color, _ a: String, _ b: String) -> some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            ZStack {
                Circle().stroke(Theme.line, lineWidth: 6)
                // what is left of the phase, as on the phone
                Circle().trim(from: 0, to: max(0, 1 - d.progress))
                    .stroke(color, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text(d.main)
                        .font(.system(size: side * (d.main.count > 4 ? 0.27 : d.main.count > 2 ? 0.32 : 0.46), weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(d.countdown ? color : .white)
                        .minimumScaleFactor(0.5).lineLimit(1)
                    if !a.isEmpty { Text(a).font(.caption2.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.6) }
                    if !b.isEmpty { Text(b).font(.caption2).foregroundStyle(.white.opacity(0.65)).lineLimit(1).minimumScaleFactor(0.7) }
                }
                .padding(.horizontal, 14)
            }
            .frame(width: side, height: side)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .padding(3)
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
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(color))
                .foregroundStyle(Theme.onAction)
                .disabled(!engine.running)
            } else {
                Text(info(d.seg).0).font(.footnote).frame(maxHeight: .infinity)
            }
        }
        .frame(maxHeight: .infinity)
    }

    private func controls(_ d: Display) -> some View {
        HStack {
            Button { confirmStop = true } label: { Image(systemName: "xmark") }
                .buttonStyle(RoundButtonStyle())
                .accessibilityLabel(L("stopBtn"))
            Spacer()
            Button { controller.toggle() } label: { Image(systemName: engine.running ? "pause.fill" : "play.fill") }
                .buttonStyle(RoundButtonStyle(main: true))
                .accessibilityLabel(L(engine.running ? "pause" : "cont"))
            Spacer()
            if d.seg.fin {
                Button { engine.finishNow() } label: { Image(systemName: "checkmark") }
                    .buttonStyle(RoundButtonStyle())
                    .accessibilityLabel(L("finBtn"))
            } else {
                Color.clear.frame(width: 34, height: 34)   // keeps the pause button in the middle
            }
        }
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
            Text(d.seg.lbl).font(.system(.headline, design: .rounded).weight(.bold)).foregroundStyle(color.opacity(0.7))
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
