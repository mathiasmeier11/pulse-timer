import Foundation

// Workout model and segment builder: a line-by-line port of index.html ("data" and "segments", build()).
// Pure Foundation, so scripts/watch-port-check can compile it on the Mac and compare it with the web version.

/// Localized string from the String Catalog, with the web app's `{name}` placeholders.
func L(_ key: String, _ vars: [String: String] = [:]) -> String {
    var s = String(localized: String.LocalizationValue(key))
    for (k, v) in vars { s = s.replacingOccurrences(of: "{\(k)}", with: v) }
    return s
}

private func pad(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }

/// index.html fmt(): m:ss or h:mm:ss
func fmt(_ seconds: Double) -> String {
    let s = max(0, Int(seconds.rounded()))
    let h = s / 3600, m = s % 3600 / 60, x = s % 60
    return h > 0 ? "\(h):\(pad(m)):\(pad(x))" : "\(m):\(pad(x))"
}

/// index.html fmtS(): "45 s", "2 min", "∞"
func fmtS(_ s: Double) -> String {
    if s == .infinity { return "∞" }
    let i = Int(s)
    if i < 60 { return "\(i) s" }
    if i % 60 == 0 && i < 3600 { return "\(i / 60) min" }
    return fmt(s)
}

enum Mode: String, CaseIterable, Codable, Identifiable {
    case emom, custom, tabata, fortime, amrap
    var id: String { rawValue }
    var nameKey: String {
        switch self {
        case .tabata: return "mTabata"
        case .emom: return "mEmom"
        case .amrap: return "mAmrap"
        case .fortime: return "mFortime"
        case .custom: return "mCustom"
        }
    }
    var name: String { L(nameKey) }

    /// index.html DEF
    var defaults: [String: Int] {
        switch self {
        case .tabata: return ["prep": 10, "work": 20, "rest": 10, "rounds": 8, "cycles": 1, "cycleRest": 60, "cool": 0]
        case .emom: return ["prep": 10, "every": 60, "rounds": 10]
        case .amrap: return ["prep": 10, "dur": 720]
        case .fortime: return ["prep": 10, "cap": 900]
        case .custom: return ["prep": 10, "sets": 3, "setRest": 60]
        }
    }

    /// index.html FIELDS
    var fields: [Field] {
        switch self {
        case .tabata: return [
            Field(key: "work", label: "fWork", time: true, min: 5, max: 3600, kind: .work),
            Field(key: "rest", label: "fRest", time: true, min: 0, max: 3600, kind: .rest),
            Field(key: "rounds", label: "fRounds", time: false, min: 1, max: 99, kind: nil),
            Field(key: "cycles", label: "fCycles", time: false, min: 1, max: 30, kind: nil),
            Field(key: "cycleRest", label: "fCycleRest", time: true, min: 0, max: 3600, kind: .crest),
            Field(key: "prep", label: "fPrep", time: true, min: 0, max: 300, kind: .prep),
            Field(key: "cool", label: "fCool", time: true, min: 0, max: 3600, kind: .cool)]
        case .emom: return [
            Field(key: "every", label: "fEvery", time: true, min: 10, max: 3600, kind: .work),
            Field(key: "rounds", label: "fRounds", time: false, min: 1, max: 120, kind: nil),
            Field(key: "prep", label: "fPrep", time: true, min: 0, max: 300, kind: .prep)]
        case .amrap: return [
            Field(key: "dur", label: "fDur", time: true, min: 30, max: 7200, kind: .work),
            Field(key: "prep", label: "fPrep", time: true, min: 0, max: 300, kind: .prep)]
        case .fortime: return [
            Field(key: "cap", label: "fCap", time: true, min: 0, max: 7200, kind: .work),
            Field(key: "prep", label: "fPrep", time: true, min: 0, max: 300, kind: .prep)]
        case .custom: return [
            Field(key: "sets", label: "fSets", time: false, min: 1, max: 50, kind: nil),
            Field(key: "setRest", label: "fSetRest", time: true, min: 0, max: 3600, kind: .crest),
            Field(key: "prep", label: "fPrep", time: true, min: 0, max: 300, kind: .prep)]
        }
    }
}

enum Kind: String, Codable { case prep, work, rest, crest, cool }

struct Field: Identifiable {
    let key: String
    let label: String
    let time: Bool
    let min: Int
    let max: Int
    let kind: Kind?
    var id: String { key }

    /// index.html stp(): the step of the +/- buttons, used here as the Digital Crown detents
    static func step(_ x: Int) -> Int { x < 60 ? 5 : x < 300 ? 15 : x < 1200 ? 30 : 60 }

    /// every value the Crown can pick, the same grid as the +/- buttons of the phone (plus the current value)
    func values(including current: Int) -> [Int] {
        var out: [Int] = []
        if time {
            var v = min
            while v <= max { out.append(v); let s = Field.step(v); v = (v + s) / s * s }
        } else {
            out = Array(min...max)
        }
        if current >= min && current <= max && !out.contains(current) { out.append(current); out.sort() }
        return out
    }
}

/// One exercise of a circuit (index.html cfg.custom.items)
struct Item: Codable, Equatable, Hashable {
    var n: String
    var t: Int
    var k: Kind
}

/// The settings of one mode (index.html cfg[mode]): the numeric fields, plus the items of a circuit.
struct ModeConfig: Codable, Equatable, Hashable {
    var v: [String: Int]
    var items: [Item] = []

    subscript(key: String) -> Int {
        get { v[key] ?? 0 }
        set { v[key] = newValue }
    }

    static func defaults(_ m: Mode) -> ModeConfig {
        ModeConfig(v: m.defaults, items: m == .custom ? defaultItems() : [])
    }

    /// index.html Object.assign(clone(DEF[m]), saved): the defaults overwritten by whatever was saved
    static func merged(_ m: Mode, _ raw: [String: Any]?) -> ModeConfig {
        var c = defaults(m)
        guard let raw = raw else { return c }
        for k in m.defaults.keys {
            if let n = raw[k] as? NSNumber { c.v[k] = n.intValue }
        }
        if m == .custom, let list = raw["items"] as? [[String: Any]] {
            c.items = list.map { Item(n: $0["n"] as? String ?? "", t: ($0["t"] as? NSNumber)?.intValue ?? 0,
                                      k: ($0["k"] as? String) == "rest" ? .rest : .work) }
        }
        return c
    }

    static func defaultItems() -> [Item] {
        items([("xBurpees", 40), ("xRest", 20), ("xJump", 40), ("xRest", 20), ("xClimb", 40)])
    }

    /// index.html items()
    static func items(_ l: [(String, Int)]) -> [Item] {
        l.map { Item(n: L($0.0), t: $0.1, k: $0.0 == "xRest" ? .rest : .work) }
    }
}

struct Preset: Identifiable, Hashable {
    let id: String
    let name: String
    let mode: Mode
    let cfg: ModeConfig
    var user: Bool = false
}

/// index.html builtins()
func builtins() -> [Preset] {
    func t(_ p: Int, _ w: Int, _ r: Int, _ n: Int, _ c: Int) -> ModeConfig {
        ModeConfig(v: ["prep": p, "work": w, "rest": r, "rounds": n, "cycles": c, "cycleRest": 60, "cool": 0])
    }
    let list: [(String, Mode, ModeConfig)] = [
        ("Tabata 20/10", .tabata, t(10, 20, 10, 8, 1)),
        (L("bTab4"), .tabata, t(10, 20, 10, 8, 4)),
        ("HIIT 40/20", .tabata, t(10, 40, 20, 10, 1)),
        ("30/30 × 10", .tabata, t(10, 30, 30, 10, 1)),
        ("45/15 × 12", .tabata, t(10, 45, 15, 12, 1)),
        (L("bBox"), .tabata, t(10, 180, 60, 6, 1)),
        ("EMOM 10", .emom, ModeConfig(v: ["prep": 10, "every": 60, "rounds": 10])),
        ("EMOM 20", .emom, ModeConfig(v: ["prep": 10, "every": 60, "rounds": 20])),
        ("E2MOM 16", .emom, ModeConfig(v: ["prep": 10, "every": 120, "rounds": 8])),
        ("E30s × 20", .emom, ModeConfig(v: ["prep": 10, "every": 30, "rounds": 20])),
        ("AMRAP 8", .amrap, ModeConfig(v: ["prep": 10, "dur": 480])),
        ("AMRAP 12", .amrap, ModeConfig(v: ["prep": 10, "dur": 720])),
        ("AMRAP 20", .amrap, ModeConfig(v: ["prep": 10, "dur": 1200])),
        ("Cap 10 min", .fortime, ModeConfig(v: ["prep": 10, "cap": 600])),
        ("Cap 20 min", .fortime, ModeConfig(v: ["prep": 10, "cap": 1200])),
        (L("bNoLim"), .fortime, ModeConfig(v: ["prep": 10, "cap": 0])),
        (L("bFull"), .custom, ModeConfig.defaults(.custom)),
        (L("bCali"), .custom, ModeConfig(v: ["prep": 10, "sets": 3, "setRest": 60], items: ModeConfig.items([
            ("xMuscle", 60), ("xRest", 60), ("xDips", 60), ("xRest", 60), ("xPull", 60), ("xRest", 60), ("xPush", 60)]))),
        (L("bFlex"), .custom, ModeConfig(v: ["prep": 10, "sets": 1, "setRest": 60], items: ModeConfig.items([
            ("xHamLieL", 45), ("xRest", 15), ("xHamLieR", 45), ("xRest", 15), ("xHamLieL", 45), ("xRest", 15), ("xHamLieR", 45), ("xRest", 15),
            ("xFold", 45), ("xRest", 15), ("xFold", 45), ("xRest", 15), ("xHamStL", 45), ("xRest", 15), ("xHamStR", 45), ("xRest", 15),
            ("xGoodM", 40), ("xRest", 15), ("xGoodM", 40)])))
    ]
    return list.enumerated().map { Preset(id: "b\($0.offset)", name: $0.element.0, mode: $0.element.1, cfg: $0.element.2) }
}

/// A phase of the workout (index.html segment object). Times: d in seconds (may be infinite), s/e in ms.
struct Segment: Equatable {
    var k: Kind
    var d: Double
    var lbl: String
    var r: Int? = nil, R: Int? = nil
    var c: Int? = nil, C: Int? = nil
    var i: Int? = nil, I: Int? = nil
    var tap = false, up = false, fin = false, cust = false
    var s: Double = 0, e: Double = 0
}

/// index.html build(mode, c)
func build(_ mode: Mode, _ c: ModeConfig) -> [Segment] {
    var S: [Segment] = []
    if c["prep"] > 0 { S.append(Segment(k: .prep, d: Double(c["prep"]), lbl: L("pPrep"))) }
    switch mode {
    case .tabata:
        let rounds = c["rounds"], cycles = c["cycles"]
        if cycles >= 1 {
            for cy in 1...cycles {
                if rounds >= 1 {
                    for r in 1...rounds {
                        S.append(Segment(k: .work, d: Double(c["work"]), lbl: L("pWork"), r: r, R: rounds, c: cy, C: cycles))
                        let lastR = r == rounds
                        if c["rest"] > 0 && !(lastR && (cy == cycles || c["cycleRest"] > 0)) {
                            S.append(Segment(k: .rest, d: Double(c["rest"]), lbl: L("pRest"), r: r, R: rounds, c: cy, C: cycles))
                        }
                    }
                }
                if cy < cycles && c["cycleRest"] > 0 {
                    S.append(Segment(k: .crest, d: Double(c["cycleRest"]), lbl: L("pBlock"), c: cy, C: cycles))
                }
            }
        }
        if c["cool"] > 0 { S.append(Segment(k: .cool, d: Double(c["cool"]), lbl: L("pCool"))) }
    case .emom:
        let rounds = c["rounds"], every = c["every"]
        if rounds >= 1 {
            for r in 1...rounds {
                S.append(Segment(k: .work, d: Double(every), lbl: every == 60 ? "EMOM" : L("pInterval"), r: r, R: rounds))
            }
        }
    case .amrap:
        S.append(Segment(k: .work, d: Double(c["dur"]), lbl: "AMRAP", tap: true))
    case .fortime:
        S.append(Segment(k: .work, d: c["cap"] > 0 ? Double(c["cap"]) : .infinity, lbl: "For Time", tap: true, up: true, fin: true))
    case .custom:
        let it = c.items.filter { $0.t > 0 }
        let sets = c["sets"]
        if sets >= 1 {
            for s in 1...sets {
                for (j, i) in it.enumerated() {
                    S.append(Segment(k: i.k, d: Double(i.t), lbl: i.n.isEmpty ? L(i.k == .work ? "pWork" : "pRest") : i.n,
                                     r: s, R: sets, i: j + 1, I: it.count, cust: true))
                }
                if s < sets && c["setRest"] > 0 {
                    S.append(Segment(k: .crest, d: Double(c["setRest"]), lbl: L("pRoundRest"), r: s, R: sets))
                }
            }
        }
    }
    var t: Double = 0
    for n in S.indices { S[n].s = t * 1000; t += S[n].d; S[n].e = t * 1000 }
    return S
}

/// index.html isLast(): the last work interval of a multi-round workout
func isLast(_ g: Segment) -> Bool {
    g.k == .work && (g.R ?? 0) > 1 && g.r == g.R && (g.C == nil || g.c == g.C) && !g.cust
}

/// index.html info(): the two small lines under the phase name
func info(_ g: Segment) -> (String, String) {
    func n(_ x: Int?) -> String { x.map(String.init) ?? "" }
    let vars = ["r": n(g.r), "R": n(g.R), "c": n(g.c), "C": n(g.C), "i": n(g.i), "I": n(g.I)]
    if g.cust { return (L("iTour", vars), g.i != nil ? L("iEx", vars) : "") }
    if g.R != nil { return (L("iRound", vars), (g.C ?? 0) > 1 ? L("iBlock", vars) : "") }
    if (g.C ?? 0) > 1 { return (L("iBlockDone", vars), "") }
    if g.tap { return (L(g.up ? "iFast" : "iMax"), "") }
    return (g.k == .prep ? L("iPrep") : g.lbl, "")
}

/// Short summary of a mode's settings, for the lists (index.html renderHero: sub)
func totalSeconds(_ mode: Mode, _ c: ModeConfig) -> Double {
    build(mode, c).filter { $0.k != .prep }.reduce(0) { $0 + $1.d }
}

/// Where the athlete stands in the current round or block: one dot per exercise (circuit) or per round (Tabata, EMOM).
struct StepTrack: Equatable {
    var count: Int
    var done: Int        // steps already finished
    var current: Int?    // step being worked, nil while resting or getting ready
}

/// nil when there is nothing to count (AMRAP, For Time, a single step)
func stepTrack(_ segs: [Segment], _ index: Int) -> StepTrack? {
    guard segs.indices.contains(index), let first = segs.first(where: { $0.k == .work }), !first.tap else { return nil }
    let g = segs[index]
    // the work phases of the same circuit round, or of the same Tabata block; get-ready shows the first group, cool-down the last
    let ref = g.k == .prep ? first : g.k == .cool ? (segs.last { $0.k == .work } ?? first) : g
    let group = segs.indices.filter { segs[$0].k == .work && (first.cust ? segs[$0].r == ref.r : segs[$0].c == ref.c) }
    guard group.count > 1 else { return nil }
    return StepTrack(count: group.count, done: group.filter { $0 < index }.count, current: group.firstIndex(of: index))
}
