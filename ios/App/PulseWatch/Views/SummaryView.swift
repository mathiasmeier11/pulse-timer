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
                    Text(L("doneH")).font(.footnote.weight(.heavy)).foregroundStyle(Theme.rest)
                    Text(s.big).font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                    Text(s.label).font(.caption2).foregroundStyle(Theme.muted)
                    VStack(spacing: 4) {
                        ForEach(Array(s.stats.enumerated()), id: \.offset) { _, st in
                            stat(st.0, st.1)
                        }
                        if workout.calories > 0 { stat("\(Int(workout.calories))", "kcal") }
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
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
                    Button { controller.close() } label: { Text(L("ok")).frame(maxWidth: .infinity) }
                        .tint(Theme.work)
                }
            }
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
