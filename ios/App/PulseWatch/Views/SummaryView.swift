import SwiftUI

/// The end of the workout (index.html finish()): main figure, stats, splits.
struct SummaryView: View {
    @EnvironmentObject var controller: Controller
    @EnvironmentObject var engine: Engine
    @EnvironmentObject var workout: WorkoutManager

    var body: some View {
        if let s = engine.summary {
            ScrollView {
                VStack(spacing: 6) {
                    Image(systemName: "checkmark").font(.system(size: 17, weight: .bold)).foregroundStyle(Theme.onAction)
                        .frame(width: 36, height: 36).background(Circle().fill(Theme.rest))
                        .accessibilityHidden(true)
                    Text(L("doneH")).font(.system(.headline, design: .rounded).weight(.bold))
                    Text(s.big).font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                    Text(s.label).font(.caption2).foregroundStyle(Theme.muted)
                    VStack(spacing: 4) {
                        // the main figure is not repeated below
                        ForEach(Array(s.stats.filter { $0.1 != s.label }.enumerated()), id: \.offset) { _, st in
                            stat(st.0, st.1)
                        }
                        if workout.calories > 0 { stat("\(Int(workout.calories))", "kcal") }
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.card))
                    if !s.splits.isEmpty {
                        VStack(spacing: 2) {
                            ForEach(Array(s.splits.enumerated()), id: \.offset) { _, sp in
                                HStack {
                                    Text(sp.0).font(.caption2)
                                    Spacer()
                                    Text(sp.1).font(.caption2.monospacedDigit())
                                    Text("(\(sp.2))").font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                                }
                            }
                        }
                    }
                    Button { controller.close() } label: { Text(L("ok")) }
                        .buttonStyle(ActionButtonStyle())
                        .padding(.top, 4)
                }
            }
            .background(Theme.background.ignoresSafeArea())
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        HStack {
            Text(label).font(.caption2).foregroundStyle(Theme.muted)
            Spacer()
            Text(value).font(.footnote.monospacedDigit().weight(.semibold))
        }
    }
}
