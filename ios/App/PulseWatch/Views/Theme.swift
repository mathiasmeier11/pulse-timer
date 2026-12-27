import SwiftUI

/// The palette of the phone app: a night sky, and colour only where it means something
/// (orange = work, blue = rest, violet = rest between rounds, white = the main action).
enum Theme {
    static let bg = Color(hex: 0x05060F)
    static let sky = Color(hex: 0x16245E)
    static let card = Color(hex: 0x171B30)
    static let control = Color(hex: 0x272D49)
    static let line = Color.white.opacity(0.14)
    static let muted = Color(hex: 0xA3ABC6)
    static let action = Color(hex: 0xE6EEFF)
    static let onAction = Color(hex: 0x0C1230)
    static let work = Color(hex: 0xFF8D4D)
    static let rest = Color(hex: 0x52B6FF)
    static let crest = Color(hex: 0xA48CFF)
    static let prep = Color(hex: 0xD5E0FF)
    static let cool = Color(hex: 0x8FE3E6)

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

    /// night blue at the top, fading to near black
    static var background: LinearGradient {
        LinearGradient(colors: [sky, bg], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.6))
    }

    /// the running screen takes the colour of the phase
    static func phaseBackground(_ k: Kind) -> LinearGradient {
        LinearGradient(colors: [color(k).opacity(0.42), color(k).opacity(0.1)], startPoint: .top, endPoint: .bottom)
    }
}

extension Mode {
    var icon: String {
        switch self {
        case .tabata: return "waveform"
        case .emom: return "clock"
        case .amrap: return "arrow.clockwise"
        case .fortime: return "flag"
        case .custom: return "list.bullet"
        }
    }
}

extension Field {
    var icon: String {
        switch key {
        case "work", "every", "dur": return "dumbbell"
        case "rest", "cycleRest", "setRest": return "moon"
        case "rounds", "cycles", "sets": return "repeat"
        case "cap": return "flag"
        case "cool": return "wind"
        default: return "timer"
        }
    }
}

/// The main action: a white button with dark text
struct ActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded).weight(.bold))
            .foregroundStyle(Theme.onAction)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.action))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

/// A round button of the running screen; the main one is white
struct RoundButtonStyle: ButtonStyle {
    var main = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: main ? 18 : 15, weight: .bold))
            .foregroundStyle(main ? Theme.onAction : .white)
            .frame(width: main ? 42 : 34, height: main ? 42 : 34)
            .background(Circle().fill(main ? Theme.action : Color.white.opacity(0.14)))
            .contentShape(Circle())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// The whole workout on one line of colour (the get-ready phase is left out, as on the phone)
struct WorkoutStrip: View {
    let segs: [Segment]

    var body: some View {
        let phases = segs.filter { $0.k != .prep }
        let total = phases.reduce(0) { $0 + $1.d }
        Canvas { ctx, size in
            guard total.isFinite, total > 0 else {
                ctx.fill(Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: size.height / 2), with: .color(Theme.work))
                return
            }
            // gaps only while the pieces stay readable
            let gap: CGFloat = phases.count <= 40 ? 1.5 : 0
            let width = size.width - gap * CGFloat(max(0, phases.count - 1))
            var x: CGFloat = 0
            for g in phases {
                let w = width * CGFloat(g.d / total)
                ctx.fill(Path(roundedRect: CGRect(x: x, y: 0, width: w, height: size.height), cornerRadius: min(2, w / 2)),
                         with: .color(Theme.color(g.k)))
                x += w + gap
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}

/// The line with dots at the top of the running screen: done, now, next
struct StepLine: View {
    let track: StepTrack
    let color: Color

    var body: some View {
        Canvas { ctx, size in
            let n = track.count, y = size.height / 2
            // small dots when there are many steps, so that they never touch
            let r = min(4, (size.width / CGFloat(n)) * 0.3)
            let inset: CGFloat = 6
            func x(_ i: Int) -> CGFloat { inset + (size.width - 2 * inset) * CGFloat(i) / CGFloat(n - 1) }
            func line(_ a: CGFloat, _ b: CGFloat, _ c: Color) {
                var p = Path(); p.move(to: CGPoint(x: a, y: y)); p.addLine(to: CGPoint(x: b, y: y))
                ctx.stroke(p, with: .color(c), lineWidth: 1.5)
            }
            func dot(_ i: Int, _ radius: CGFloat, _ c: Color) {
                ctx.fill(Path(ellipseIn: CGRect(x: x(i) - radius, y: y - radius, width: 2 * radius, height: 2 * radius)), with: .color(c))
            }
            line(x(0), x(n - 1), .white.opacity(0.25))
            let reached = track.current ?? max(0, track.done - 1)
            if reached > 0 { line(x(0), x(reached), .white) }
            for i in 0..<n where i != track.current {
                dot(i, r, i < track.done ? .white : Color(white: 0.45))
            }
            if let c = track.current { dot(c, r + 2, color) }
        }
        .frame(height: 12)
        .accessibilityHidden(true)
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
