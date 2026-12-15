// Rebuilds every workout of web.json with the Swift port (ios/App/PulseWatch/Core/Workout.swift) and prints the same JSON.
import Foundation

let web = try! JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))) as! [[String: Any]]
let presets = builtins()
var out: [[String: Any]] = []
for entry in web {
    let name = entry["name"] as! String
    let tag = String(name.split(separator: " ")[0])
    let mode: Mode, cfg: ModeConfig, label: String
    if tag == "default" {
        mode = Mode(rawValue: String(name.split(separator: " ")[1]))!; cfg = .defaults(mode); label = name
    } else if tag.hasPrefix("b") {
        let p = presets[Int(tag.dropFirst())!]; mode = p.mode; cfg = p.cfg; label = "\(tag) \(p.name)"
    } else {
        mode = Mode(rawValue: entry["mode"] as! String)!; cfg = .merged(mode, entry["cfg"] as? [String: Any]); label = name
    }
    let segs: [[String: Any]] = build(mode, cfg).map { g in
        var o: [String: Any] = ["k": g.k.rawValue, "d": g.d.isInfinite ? "inf" : g.d as Any, "lbl": g.lbl, "s": g.s, "e": g.e.isInfinite ? "inf" : g.e as Any]
        for (k, v) in [("r", g.r), ("R", g.R), ("c", g.c), ("C", g.C), ("i", g.i), ("I", g.I)] { if let v = v { o[k] = v } }
        for (k, v) in [("tap", g.tap), ("up", g.up), ("fin", g.fin), ("cust", g.cust)] where v { o[k] = true }
        return o
    }
    out.append(["name": label, "segs": segs])
}
print(String(data: try! JSONSerialization.data(withJSONObject: out, options: [.sortedKeys]), encoding: .utf8)!)
