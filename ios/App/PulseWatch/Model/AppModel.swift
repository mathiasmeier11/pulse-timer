import Foundation

/// The settings of the phone app that matter on the watch (index.html `set`)
struct WatchSettings: Equatable {
    var voice = true
    var half = false
    var coach = ""
    var lang = "en"
}

/// The coaches (index.html VOICES): id and language
let VOICES: [(id: String, lang: String)] = [("camille", "fr"), ("mike", "en"), ("rex", "en"), ("jay", "en"), ("bass", "en"),
                                            ("kate", "en"), ("dora", "es"), ("nicola", "it"), ("thorsten", "de")]

/// Workout settings, presets and phone settings: saved on the watch, replaced by what the iPhone sends.
final class AppModel: ObservableObject {
    @Published var cfg: [Mode: ModeConfig] = [:]
    @Published private(set) var presets: [Preset] = []
    @Published private(set) var settings = WatchSettings()
    @Published private(set) var synced = false

    private let defaults = UserDefaults.standard
    private static let contextKey = "pulse.context"   // the last application context received from the phone
    private static let cfgKey = "pulse.watch.cfg"      // what was changed on the watch since

    init() {
        for m in Mode.allCases { cfg[m] = .defaults(m) }
        if let data = defaults.data(forKey: Self.contextKey),
           let ctx = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            apply(ctx, persist: false)
        }
        if let data = defaults.data(forKey: Self.cfgKey),
           let local = try? JSONDecoder().decode([String: ModeConfig].self, from: data) {
            for (k, v) in local { if let m = Mode(rawValue: k) { cfg[m] = v } }
        }
    }

    func config(_ m: Mode) -> ModeConfig { cfg[m] ?? .defaults(m) }

    func update(_ m: Mode, _ c: ModeConfig) {
        cfg[m] = c
        let enc = Dictionary(uniqueKeysWithValues: cfg.map { ($0.key.rawValue, $0.value) })
        if let data = try? JSONEncoder().encode(enc) { defaults.set(data, forKey: Self.cfgKey) }
    }

    /// The application context of the PulseWatch plugin: {cfg, presets, set}, as saved in the phone's localStorage.
    func apply(_ ctx: [String: Any], persist: Bool = true) {
        if persist {
            if let data = try? JSONSerialization.data(withJSONObject: ctx) { defaults.set(data, forKey: Self.contextKey) }
            defaults.removeObject(forKey: Self.cfgKey)   // the phone is newer than the watch's own edits
        }
        if let c = ctx["cfg"] as? [String: Any] {
            for m in Mode.allCases { cfg[m] = .merged(m, c[m.rawValue] as? [String: Any]) }
        }
        if let list = ctx["presets"] as? [[String: Any]] {
            presets = list.compactMap { p in
                guard let m = (p["m"] as? String).flatMap(Mode.init(rawValue:)) else { return nil }
                return Preset(id: p["id"] as? String ?? UUID().uuidString, name: p["n"] as? String ?? L("myPreset"),
                              mode: m, cfg: .merged(m, p["d"] as? [String: Any]), user: true)
            }
        }
        if let s = ctx["set"] as? [String: Any] {
            var w = WatchSettings()
            w.voice = s["voice"] as? Bool ?? true
            w.half = s["half"] as? Bool ?? false
            w.coach = s["coach"] as? String ?? ""
            w.lang = s["lang"] as? String ?? "en"
            settings = w
        }
        synced = true
    }

    /// The selected coach, or the first one of the phone's language (index.html coach()/coachLang())
    var coach: String {
        if VOICES.contains(where: { $0.id == settings.coach }) { return settings.coach }
        let lang = settings.lang.isEmpty ? (Locale.current.language.languageCode?.identifier ?? "en") : settings.lang
        return VOICES.first { $0.lang == lang }?.id ?? "mike"
    }
}
