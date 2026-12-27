import SwiftUI

/// The settings of one mode, each field turned with the Digital Crown, and the Start button.
struct DetailView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var controller: Controller
    let mode: Mode

    var body: some View {
        let c = model.config(mode)
        List {
            Section {
                VStack(alignment: .leading, spacing: 5) {
                    Text(durationText(mode, c))
                        .font(.system(size: 40, weight: .bold, design: .rounded).monospacedDigit())
                    WorkoutStrip(segs: build(mode, c))
                    Text(describe(mode, c)).font(.caption2).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .listRowBackground(Color.clear)
                Button { controller.start(mode) } label: { Label(L("wStart"), systemImage: "play.fill") }
                    .buttonStyle(ActionButtonStyle())
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }
            Section {
                ForEach(mode.fields.filter { !(mode == .tabata && $0.key == "cycleRest" && c["cycles"] < 2) }) { f in
                    NavigationLink { FieldEditor(mode: mode, field: f) } label: {
                        HStack(spacing: 6) {
                            Image(systemName: f.icon).font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Theme.color(f.kind)).frame(width: 18)
                            Text(L(f.label)).font(.footnote).lineLimit(2)
                            Spacer(minLength: 4)
                            Text(value(f, c[f.key])).font(.body.monospacedDigit().weight(.semibold))
                        }
                    }
                }
            }
            if mode == .custom {
                Section {
                    ForEach(Array(c.items.enumerated()), id: \.offset) { _, it in
                        HStack(spacing: 6) {
                            Image(systemName: it.k == .work ? "dumbbell" : "moon").font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Theme.color(it.k)).frame(width: 18)
                            Text(it.n.isEmpty ? L(it.k == .work ? "pWork" : "pRest") : it.n).font(.footnote).lineLimit(1)
                            Spacer(minLength: 4)
                            Text(fmt(Double(it.t))).font(.footnote.monospacedDigit())
                        }
                    }
                } header: {
                    Text(L("exercises"))
                } footer: {
                    Text(L("wEditOnPhone"))
                }
            }
        }
        .navigationTitle(mode.name)
        .containerBackground(Theme.background, for: .navigation)
    }

    private func value(_ f: Field, _ v: Int) -> String {
        f.time ? (v == 0 ? "—" : fmt(Double(v))) : String(v)
    }
}

/// One value, picked with the Digital Crown (or − / +) on the same steps as the phone's buttons.
struct FieldEditor: View {
    @EnvironmentObject var model: AppModel
    let mode: Mode
    let field: Field
    @State private var index: Double = 0
    @State private var values: [Int] = []

    var body: some View {
        VStack(spacing: 6) {
            Text(L(field.label)).font(.footnote).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            Text(text)
                .font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(Theme.color(field.kind) == Theme.muted ? .white : Theme.color(field.kind))
                .focusable()
                .digitalCrownRotation($index, from: 0, through: Double(max(0, values.count - 1)), by: 1,
                                      sensitivity: .medium, isContinuous: false, isHapticFeedbackEnabled: true)
            HStack(spacing: 20) {
                Button { index = max(0, index.rounded() - 1) } label: { Image(systemName: "minus") }
                    .accessibilityLabel(L("less"))
                Button { index = min(Double(max(0, values.count - 1)), index.rounded() + 1) } label: { Image(systemName: "plus") }
                    .accessibilityLabel(L("more"))
            }
            .buttonStyle(RoundButtonStyle())
        }
        .containerBackground(Theme.background, for: .navigation)
        .onAppear {
            let cur = model.config(mode)[field.key]
            values = field.values(including: cur)
            index = Double(values.firstIndex(of: cur) ?? 0)
        }
        .onChange(of: index) { _, i in
            guard !values.isEmpty else { return }
            var c = model.config(mode)
            let v = values[max(0, min(values.count - 1, Int(i.rounded())))]
            if c[field.key] != v { c[field.key] = v; model.update(mode, c) }
        }
    }

    private var current: Int {
        guard !values.isEmpty else { return 0 }
        return values[max(0, min(values.count - 1, Int(index.rounded())))]
    }

    private var text: String { field.time ? (current == 0 ? "—" : fmt(Double(current))) : String(current) }
}
