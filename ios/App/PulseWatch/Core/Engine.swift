import Foundation

/// What the engine asks for at each phase change and countdown second (haptics and voice live in Cues.swift).
enum Cue: Equatable {
    case prep, work, lastRound, rest, blockRest, cool
    case count(Int)      // 3, 2, 1
    case half
    case done
}

/// End-of-workout figures (index.html finish())
struct Summary: Equatable {
    var big: String
    var label: String
    var stats: [(String, String)]
    var splits: [(String, String, String)]   // name, time, split duration
    var elapsed: Double                       // seconds

    static func == (a: Summary, b: Summary) -> Bool { a.big == b.big && a.label == b.label && a.elapsed == b.elapsed }
}

/// What the running screen shows at a given moment
struct Display {
    var index: Int
    var seg: Segment
    var next: Segment?
    var main: String          // big remaining (or elapsed) time
    var left: String          // "4:10 left"
    var progress: Double      // 0...1 of the current phase
    var total: Double         // 0...1 of the workout (0 if open-ended)
    var countdown: Bool       // last 3 seconds of a phase
}

/// The timer: a port of index.html "engine" (start, tick, pp, finish). Elapsed = base + (now - t0) while running.
final class Engine: ObservableObject {
    @Published private(set) var active = false
    @Published private(set) var running = false
    @Published private(set) var taps: [Double] = []      // ms from the start of the tap segment
    @Published private(set) var summary: Summary?
    @Published private(set) var index = -1

    private(set) var mode: Mode = .tabata
    private(set) var segs: [Segment] = []
    private(set) var total: Double = 0                   // ms, may be infinite
    private var base: Double = 0, t0 = Date(), lastTick = Date(), lastS: Int? = nil
    private var timer: Timer?
    var onCue: ((Cue) -> Void)?
    var onFinish: ((_ summary: Summary, _ elapsed: Double) -> Void)?
    /// halfway cue, from the phone's settings
    var halfway = false

    var hasTap: Bool { segs.contains { $0.tap } }
    var hasFinish: Bool { segs.contains { $0.fin } }

    func elapsed(at now: Date = Date()) -> Double { base + (running ? now.timeIntervalSince(t0) * 1000 : 0) }

    private func segAt(_ e: Double) -> Int {
        for (i, g) in segs.enumerated() where e < g.e { return i }
        return segs.count - 1
    }

    func start(_ m: Mode, _ c: ModeConfig) {
        let s = build(m, c)
        guard let last = s.last else { return }
        mode = m; segs = s; total = last.e; base = 0; t0 = Date(); lastTick = Date(); lastS = nil
        taps = []; summary = nil; index = -1; running = true; active = true
        timer?.invalidate()
        let t = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        tick()
    }

    func tick(now: Date = Date()) {
        guard active, summary == nil else { return }
        let e = elapsed(at: now), fresh = now.timeIntervalSince(lastTick) < 1.5
        lastTick = now
        if e >= total { finish(manual: false, quiet: !fresh); return }
        let i = segAt(e), g = segs[i], inS = e - g.s, dms = g.d * 1000
        if i != index {
            let first = index == -1
            index = i; lastS = nil
            if (fresh || first) && running { cue(g) }
        }
        let s = g.up ? Int((inS / 1000).rounded(.down)) : Int(((dms - inS) / 1000).rounded(.up))
        if s != lastS {
            if running && fresh && lastS != nil { secCues(g, s) }
            lastS = s
        }
    }

    /// index.html cue(): the start of a phase
    private func cue(_ g: Segment) {
        switch g.k {
        case .work: onCue?(isLast(g) ? .lastRound : .work)
        case .rest: onCue?(.rest)
        case .crest: onCue?(.blockRest)
        case .cool: onCue?(.cool)
        case .prep: onCue?(.prep)
        }
    }

    /// index.html secCues(): 3-2-1 and halfway (the watch has no motivation lines)
    private func secCues(_ g: Segment, _ s: Int) {
        if !g.up && s >= 1 && s <= 3 && g.d >= 5 { onCue?(.count(s)) }
        if halfway && g.k == .work && g.d >= 20 && g.d.isFinite {
            let h = g.up ? Int((g.d / 2).rounded(.up)) : Int((g.d / 2).rounded(.down))
            if s == h { onCue?(.half) }
        }
    }

    func display(at now: Date = Date()) -> Display? {
        guard active, !segs.isEmpty else { return nil }
        let e = min(elapsed(at: now), total)
        let i = segAt(e), g = segs[i], inS = e - g.s, dms = g.d * 1000
        let s = g.up ? Int((inS / 1000).rounded(.down)) : Int(((dms - inS) / 1000).rounded(.up))
        let main = (g.d < 60 && !g.up) ? String(s) : fmt(Double(s))
        let left = total.isInfinite ? "" : L("left", ["t": fmt(((total - e) / 1000).rounded(.up))])
        let progress = g.d.isInfinite ? (inS.truncatingRemainder(dividingBy: 60000)) / 60000 : min(1, inS / dms)
        return Display(index: i, seg: g, next: i + 1 < segs.count ? segs[i + 1] : nil, main: main, left: left,
                       progress: progress, total: total.isInfinite ? 0 : e / total,
                       countdown: !g.up && s <= 3 && running)
    }

    /// index.html pp()
    func toggle() {
        guard active, summary == nil else { return }
        if running { base = elapsed(); running = false }
        else { t0 = Date(); lastTick = Date(); running = true }
        tick()
    }

    /// AMRAP / For Time: +1 round
    func tap() {
        guard active, summary == nil else { return }
        let e = elapsed(), g = segs[segAt(e)]
        guard g.k == .work, g.tap else { return }
        taps.append(e - g.s)
    }

    /// For Time: the athlete is done
    func finishNow() {
        guard active, summary == nil, segs[segAt(elapsed())].tap else { return }
        finish(manual: true, quiet: false)
    }

    /// Stop without a summary; returns the elapsed seconds
    @discardableResult func stop() -> Double {
        let e = active ? min(elapsed(), total) / 1000 : 0
        timer?.invalidate(); timer = nil
        active = false; running = false; summary = nil; index = -1
        return e
    }

    /// index.html finish()
    private func finish(manual: Bool, quiet: Bool) {
        let e = min(elapsed(), total)
        timer?.invalidate(); timer = nil
        running = false
        if !quiet { onCue?(.done) }
        let wk = segs.first { $0.tap }
        let workT = segs.filter { $0.k == .work }.reduce(0.0) { $0 + max(0, min(e, $1.e) - $1.s) } / 1000
        // as announced before the start: without the get-ready phase
        let shown = max(0, e - (segs.first.map { $0.k == .prep ? $0.e : 0 } ?? 0)) / 1000
        var big: String, lab: String
        if let wk = wk, wk.up { big = fmt(((e - wk.s) / 1000).rounded(.down)); lab = L(manual ? "yourTime" : "capHit") }
        else if wk != nil { big = String(taps.count); lab = L(taps.count > 1 ? "roundN" : "round1") }
        else { big = fmt(shown.rounded()); lab = L("totalT") }
        var st: [(String, String)] = [(fmt(shown.rounded()), L("totalT")), (fmt(workT.rounded()), L("workT"))]
        let rounds = segs.filter { $0.k == .work && $0.e <= e + 1 }.count
        if wk == nil { st.append((String(rounds), L(mode == .custom ? "exN" : "roundsN"))) }
        else if wk?.up == true { st.append((String(taps.count), L("roundsLog"))) }
        var p = 0.0
        let splits = taps.enumerated().map { (n, t) -> (String, String, String) in
            let d = t - p; p = t
            return (L("split", ["i": String(n + 1)]), fmt((t / 1000).rounded(.down)), fmt((d / 1000).rounded()))
        }
        let sum = Summary(big: big, label: lab, stats: st, splits: splits, elapsed: e / 1000)
        summary = sum
        onFinish?(sum, e / 1000)
    }

    /// back to the list after the summary
    func close() { stop() }
}
