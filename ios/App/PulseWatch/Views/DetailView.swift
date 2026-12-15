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
                VStack(spacing: 2) {
                    Text(durationText(mode, c))
                        .font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                    Text(describe(mode, c)).font(.caption2).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
                Button { controller.start(mode) } label: {
                    Text(L("wStart")).font(.headline).frame(maxWidth: .infinity)
                }
                .listRowBackground(RoundedRectangle(cornerRadius: 22).fill(Theme.work))
                .foregroundStyle(.white)
            }
            Section {
                ForEach(mode.fields.filter { !(mode == .tabata && $0.key == "cycleRest" && c["cycles"] < 2) }) { f in
                    NavigationLink { FieldEditor(mode: mode, field: f) } label: {
                        HStack {
                            Circle().fill(Theme.color(f.kind)).frame(width: 7, height: 7).opacity(f.kind == nil ? 0 : 1)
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
                        HStack {
                            Circle().fill(Theme.color(it.k)).frame(width: 7, height: 7)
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
            HStack {
                Button { index = max(0, index.rounded() - 1) } label: { Image(systemName: "minus") }
                Button { index = min(Double(values.count - 1), index.rounded() + 1) } label: { Image(systemName: "plus") }
            }
            .buttonStyle(.bordered)
        }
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
