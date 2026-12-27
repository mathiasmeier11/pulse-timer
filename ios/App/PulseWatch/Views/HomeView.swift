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
        .navigationTitle("Eclipset")
        .containerBackground(Theme.background, for: .navigation)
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
        HStack(spacing: 8) {
            Image(systemName: m.icon).font(.system(size: 15, weight: .medium)).foregroundStyle(Theme.muted).frame(width: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(.headline, design: .rounded)).lineLimit(1).minimumScaleFactor(0.8)
                Text(describe(m, c)).font(.caption2).foregroundStyle(Theme.muted).lineLimit(2)
            }
            Spacer(minLength: 2)
            Text(durationText(m, c)).font(.system(.footnote, design: .rounded).monospacedDigit().weight(.semibold))
        }
        .padding(.vertical, 2)
    }
}
