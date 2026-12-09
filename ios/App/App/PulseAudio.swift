import UIKit
import AVFoundation
import Capacitor

/// Bridge view controller (set in Main.storyboard) that registers the app's own native plugin.
class MainViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        bridge?.registerPluginInstance(PulseAudioPlugin())
        bridge?.registerPluginInstance(PulseStorePlugin())
    }
}

/// Plays the workout cues (sounds and coach voices bundled in public/sounds) natively.
///
/// WKWebView ignores the app's audio session settings, and web audio stops the music of
/// other apps. Playing the cues with AVAudioPlayer in a mixing session means:
///  - Spotify / YouTube Music keep playing at their own volume (never paused, never lowered),
///  - each cue gets its own volume (voice / sounds sliders of the app),
///  - optionally the cues play even when the Silent switch is on.
@objc(PulseAudioPlugin)
public class PulseAudioPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "PulseAudioPlugin"
    public let jsName = "PulseAudio"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "configure", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "preload", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "play", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "stopAll", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "keepAlive", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "duck", returnType: CAPPluginReturnPromise)
    ]

    /// When the audio output is idle, iOS (and even more Bluetooth headphones) needs a moment to wake it up:
    /// the first ~100-250 ms of a sound started "cold" are lost. Two remedies:
    ///  - keep-alive: an inaudible loop (keep.wav, about -70 dB) keeps the output running while the app is open,
    ///  - a cold start runs the inaudible loop first and starts the cue `warmUp` seconds later.
    private let warmUp: TimeInterval = 0.25
    private var keepPlayer: AVAudioPlayer?
    private var keepWanted = false

    private var players: [String: AVAudioPlayer] = [:]
    private var silent = false
    private var duckOn = false
    private var configured = false
    private var sessionActive = false

    override public func load() {
        NotificationCenter.default.addObserver(self, selector: #selector(onInterruption(_:)),
                                               name: AVAudioSession.interruptionNotification, object: nil)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - JS API

    /// duck({ hold: seconds }): lowers the other apps' audio (Spotify, YouTube Music...) a little before a group of
    /// cues and brings it back after them. Called ~0.45 s ahead so iOS's own fade is done when the voice starts;
    /// repeated calls only extend the hold, so "3, 2, 1, go" is one smooth dip instead of four. Never pauses the music.
    private var ducked = false
    private var duckRelease: DispatchWorkItem?
    @objc func duck(_ call: CAPPluginCall) {
        let hold = max(0.5, min(30, call.getDouble("hold") ?? 2))
        DispatchQueue.main.async {
            if !self.ducked {
                self.ducked = true
                self.applyCategory()
                // (re)activating with .duckOthers is what starts the duck
                do { try AVAudioSession.sharedInstance().setActive(true) } catch {
                    CAPLog.print("PulseAudio: duck failed: \(error)")
                }
                self.sessionActive = true
                if self.keepWanted { self.startKeep() }
            }
            self.duckRelease?.cancel()
            let release = DispatchWorkItem { [weak self] in self?.unduck() }
            self.duckRelease = release
            DispatchQueue.main.asyncAfter(deadline: .now() + hold, execute: release)
            call.resolve()
        }
    }

    private func unduck() {
        guard ducked else { return }
        // a cue still playing: wait for it rather than cutting it
        if players.values.contains(where: { $0.isPlaying }) {
            let again = DispatchWorkItem { [weak self] in self?.unduck() }
            duckRelease = again
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: again)
            return
        }
        ducked = false
        applyCategory()
        // iOS only lifts the duck when the session is deactivated: other apps then fade back in
        keepPlayer?.stop()
        do { try AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation]) } catch {
            CAPLog.print("PulseAudio: unduck failed: \(error)")
        }
        sessionActive = false
        activate()
        if keepWanted { startKeep() }
    }

    /// configure({ silent: Bool, duck: Bool })
    @objc func configure(_ call: CAPPluginCall) {
        let silent = call.getBool("silent") ?? false
        let duck = call.getBool("duck") ?? false
        DispatchQueue.main.async {
            if !self.configured || silent != self.silent || duck != self.duckOn {
                self.silent = silent
                self.duckOn = duck
                self.applyCategory()
                self.configured = true
            }
            self.activate()
            if self.keepWanted { self.startKeep() }
            call.resolve()
        }
    }

    /// preload({ ids: ["mike/three", "ring-go", ...] })
    @objc func preload(_ call: CAPPluginCall) {
        let ids = call.getArray("ids", String.self) ?? []
        DispatchQueue.main.async {
            let loaded = ids.filter { self.player(for: $0) != nil }.count
            call.resolve(["loaded": loaded])
        }
    }

    /// play({ id: "mike/three", volume: 0...1 }) -> { duration }
    @objc func play(_ call: CAPPluginCall) {
        guard let id = call.getString("id") else {
            call.reject("Missing id")
            return
        }
        let volume = Float(max(0, min(1, call.getDouble("volume") ?? 1)))
        DispatchQueue.main.async {
            guard let player = self.player(for: id) else {
                call.reject("Unknown sound \(id)")
                return
            }
            self.ensureSession()
            let warm = self.keepPlayer?.isPlaying == true
                || self.players.values.contains(where: { $0.isPlaying })
            player.volume = volume
            if player.isPlaying { player.stop() }
            player.currentTime = 0
            var delay: TimeInterval = 0
            if !warm {
                // cold output: wake it with the inaudible loop, start the cue once it is running
                self.startKeep()
                delay = self.warmUp
            }
            if delay > 0 {
                player.play(atTime: player.deviceCurrentTime + delay)
            } else {
                player.play()
            }
            call.resolve(["duration": player.duration + delay])
        }
    }

    /// stopAll({ voicesOnly: Bool }): voice ids contain "/" ("mike/go"), sound ids do not ("ring-go").
    @objc func stopAll(_ call: CAPPluginCall) {
        let voicesOnly = call.getBool("voicesOnly") ?? false
        DispatchQueue.main.async {
            self.players.filter { !voicesOnly || $0.key.contains("/") }.values.forEach { $0.stop() }
            call.resolve()
        }
    }

    /// keepAlive({ on: Bool }): on while the app is in the foreground.
    @objc func keepAlive(_ call: CAPPluginCall) {
        let on = call.getBool("on") ?? false
        DispatchQueue.main.async {
            self.keepWanted = on
            if on {
                self.ensureSession()
                self.startKeep()
            } else {
                self.keepPlayer?.stop()
            }
            call.resolve()
        }
    }

    // MARK: - Internals

    /// Only plain sound ids are accepted (no "..", no absolute paths): files must stay inside public/sounds.
    private func player(for id: String) -> AVAudioPlayer? {
        if let existing = players[id] { return existing }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789-_/")
        guard !id.isEmpty, id.count < 64, !id.contains(".."),
              id.unicodeScalars.allSatisfy({ allowed.contains($0) }),
              let base = Bundle.main.resourceURL else { return nil }
        let url = base.appendingPathComponent("public/sounds/\(id).wav")
        guard FileManager.default.fileExists(atPath: url.path),
              let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.prepareToPlay()
        players[id] = player
        return player
    }

    private func startKeep() {
        if keepPlayer == nil, let base = Bundle.main.resourceURL {
            let url = base.appendingPathComponent("public/sounds/keep.wav")
            if let p = try? AVAudioPlayer(contentsOf: url) {
                p.numberOfLoops = -1
                p.volume = 1
                p.prepareToPlay()
                keepPlayer = p
            }
        }
        if keepPlayer?.isPlaying == false { keepPlayer?.play() }
    }

    private func ensureSession() {
        if !configured {
            applyCategory()
            configured = true
        }
        activate()
    }

    /// Every category mixes with other apps: the music is never paused. With the duck option the session stays in
    /// .playback (switching category on the fly re-routes the output and swallows sounds), so cues also play
    /// with the Silent switch on; .duckOthers is only added while cues play.
    private func applyCategory() {
        let session = AVAudioSession.sharedInstance()
        do {
            if duckOn {
                try session.setCategory(.playback, mode: .default, options: ducked ? [.mixWithOthers, .duckOthers] : [.mixWithOthers])
            } else if silent {
                // plays even with the Silent switch on
                try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            } else {
                // follows the Silent switch
                try session.setCategory(.ambient, mode: .default, options: [])
            }
        } catch {
            CAPLog.print("PulseAudio: setCategory failed: \(error)")
        }
    }

    private func activate() {
        if sessionActive { return }
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            sessionActive = true
        } catch {
            CAPLog.print("PulseAudio: setActive failed: \(error)")
        }
    }

    @objc private func onInterruption(_ notification: Notification) {
        DispatchQueue.main.async {
            self.sessionActive = false
            // after a phone call or Siri, restart the keep-alive if the app still wants it
            if let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
               AVAudioSession.InterruptionType(rawValue: raw) == .ended, self.keepWanted {
                self.activate()
                self.keepPlayer?.play()
            }
        }
    }
}
