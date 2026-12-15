import SwiftUI

/// The colours of the phone app's "Pulse" theme (index.html :root)
enum Theme {
    static let bg = Color(hex: 0x09090B)
    static let card = Color(hex: 0x17171B)
    static let line = Color(hex: 0x2A2A31)
    static let muted = Color(hex: 0x8D8D98)
    static let work = Color(hex: 0xFF2D3F)
    static let rest = Color(hex: 0x1FE0A4)
    static let crest = Color(hex: 0x0F8F69)
    static let prep = Color(hex: 0xFFB21E)
    static let cool = Color(hex: 0x5AA9FF)

    static func color(_ k: Kind?) -> Color {
        switch k {
        case .work: return work
        case .rest: return rest
        case .crest: return crest
        case .prep: return prep
        case .cool: return cool
        case nil: return muted
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

/// index.html renderHero(): one line that says what the workout is
func describe(_ m: Mode, _ c: ModeConfig) -> String {
    switch m {
    case .tabata:
        return L("subTabata", ["r": String(c["rounds"]), "w": fmtS(Double(c["work"])), "x": fmtS(Double(c["rest"]))])
            + (c["cycles"] > 1 ? L("subBlocks", ["c": String(c["cycles"])]) : "")
    case .emom: return L("subEmom", ["r": String(c["rounds"]), "e": fmtS(Double(c["every"]))])
    case .amrap: return L("subAmrap", ["d": fmtS(Double(c["dur"]))])
    case .fortime: return c["cap"] > 0 ? L("subCap", ["d": fmtS(Double(c["cap"]))]) : L("subNoCap")
    case .custom: return L("subCustom", ["n": String(c.items.filter { $0.k == .work && $0.t > 0 }.count), "s": String(c["sets"])])
    }
}

func durationText(_ m: Mode, _ c: ModeConfig) -> String {
    let t = totalSeconds(m, c)
    return t.isInfinite ? "∞" : fmt(t)
}
