import SwiftUI

/// The 5 modes, the presets saved on the iPhone and the built-in presets.
struct HomeView: View {
    @EnvironmentObject var model: AppModel
    @Binding var path: [Mode]

    var body: some View {
        List {
            Section(L("wModes")) {
                ForEach(Mode.allCases) { m in
                    NavigationLink(value: m) { row(m.name, m, model.config(m)) }
                }
            }
            if !model.presets.isEmpty {
                Section(L("wMyPresets")) {
                    ForEach(model.presets) { p in presetButton(p) }
                }
            }
            Section {
                ForEach(builtins()) { p in presetButton(p) }
            } header: {
                Text(L("wPresets"))
            } footer: {
                if !model.synced { Text(L("wSyncHint")) }
            }
        }
        .navigationTitle("Pulse")
    }

    private func presetButton(_ p: Preset) -> some View {
        Button {
            model.update(p.mode, p.cfg)
            path.append(p.mode)
        } label: {
            row(p.name, p.mode, p.cfg)
        }
    }

    private func row(_ title: String, _ m: Mode, _ c: ModeConfig) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title).font(.headline).lineLimit(1)
                Spacer(minLength: 4)
                Text(durationText(m, c)).font(.footnote.monospacedDigit()).foregroundStyle(Theme.work)
            }
            Text(describe(m, c)).font(.caption2).foregroundStyle(Theme.muted).lineLimit(2)
        }
        .padding(.vertical, 2)
    }
}
