import Foundation
import Capacitor
import WatchConnectivity

/// Sends the workout settings, presets and audio settings saved by the web app to the Apple Watch app.
///   sync({cfg, presets, set})   the latest state replaces the previous one (WCSession application context)
/// Without a paired watch, or before the session is active, it keeps the last state and sends it once it can.
@objc(PulseWatchPlugin)
public class PulseWatchPlugin: CAPPlugin, CAPBridgedPlugin, WCSessionDelegate {
    public let identifier = "PulseWatchPlugin"
    public let jsName = "PulseWatch"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "sync", returnType: CAPPluginReturnPromise)
    ]

    private var pending: [String: Any]?

    override public func load() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    @objc func sync(_ call: CAPPluginCall) {
        var ctx: [String: Any] = [:]
        for k in ["cfg", "presets", "set"] {
            if let v = call.options[k].flatMap(Self.plist) { ctx[k] = v }
        }
        guard WCSession.isSupported(), !ctx.isEmpty else { call.resolve(["sent": false]); return }
        pending = ctx
        call.resolve(["sent": send()])
    }

    /// The application context accepts property-list values only: drop nulls and anything else
    private static func plist(_ v: Any) -> Any? {
        switch v {
        case let d as [AnyHashable: Any]:
            var out: [String: Any] = [:]
            for (k, x) in d { if let k = k as? String, let x = plist(x) { out[k] = x } }
            return out
        case let a as [Any]: return a.compactMap(plist)
        case let s as String: return s
        case let n as NSNumber: return n
        default: return nil
        }
    }

    @discardableResult private func send() -> Bool {
        let s = WCSession.default
        guard let ctx = pending, s.activationState == .activated, s.isPaired, s.isWatchAppInstalled else { return false }
        do {
            try s.updateApplicationContext(ctx)
            pending = nil
            return true
        } catch {
            return false
        }
    }

    public func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async { self.send() }
    }

    public func sessionWatchStateDidChange(_ session: WCSession) {
        DispatchQueue.main.async { self.send() }
    }

    public func sessionDidBecomeInactive(_ session: WCSession) {}

    public func sessionDidDeactivate(_ session: WCSession) {
        // switching to another watch: activate again for the new one
        WCSession.default.activate()
    }
}
