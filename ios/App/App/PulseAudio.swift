import UIKit
import AVFoundation
import Capacitor

/// Bridge view controller (set in Main.storyboard) that registers the app's own native plugin.
class MainViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        bridge?.registerPluginInstance(PulseAudioPlugin())
    }
}

/// Plays the workout cues (sounds and coach voices bundled in public/sounds) natively.
///
/// WKWebView ignores the app's audio session settings, so web audio cannot mix with
/// Spotify / YouTube Music or lower ("duck") them. Playing the cues with AVAudioPlayer
/// lets the app:
///  - mix with music from other apps (never pause it),
///  - optionally duck that music only while a cue is playing,
///  - optionally play even when the Silent switch is on,
///  - apply a separate volume to each cue.
@objc(PulseAudioPlugin)
public class PulseAudioPlugin: CAPPlugin, CAPBridgedPlugin, AVAudioPlayerDelegate {
    public let identifier = "PulseAudioPlugin"
    public let jsName = "PulseAudio"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "configure", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "preload", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "play", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "stopAll", returnType: CAPPluginReturnPromise)
    ]

    private var players: [String: AVAudioPlayer] = [:]
    private var duck = false
    private var silent = false
    private var configured = false
    private var sessionActive = false
    private var deactivateWork: DispatchWorkItem?

    override public func load() {
        NotificationCenter.default.addObserver(self, selector: #selector(onInterruption(_:)),
                                               name: AVAudioSession.interruptionNotification, object: nil)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - JS API

    /// configure({ duck: Bool, silent: Bool })
    @objc func configure(_ call: CAPPluginCall) {
        let duck = call.getBool("duck") ?? false
        let silent = call.getBool("silent") ?? false
        DispatchQueue.main.async {
            if !self.configured || duck != self.duck || silent != self.silent {
                self.duck = duck
                self.silent = silent
                self.applyCategory()
                self.configured = true
            }
            if self.duck {
                self.scheduleDeactivate()
            } else {
                self.activate()
            }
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

    /// play({ id: "mike/three", volume: 0...1 })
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
            if !self.configured {
                self.applyCategory()
                self.configured = true
            }
            self.deactivateWork?.cancel()
            self.activate()
            player.volume = volume
            player.currentTime = 0
            player.play()
            call.resolve(["duration": player.duration])
        }
    }

    /// stopAll({ voicesOnly: Bool }): voice ids contain "/" ("mike/go"), sound ids do not ("ring-go").
    @objc func stopAll(_ call: CAPPluginCall) {
        let voicesOnly = call.getBool("voicesOnly") ?? false
        DispatchQueue.main.async {
            self.players.filter { !voicesOnly || $0.key.contains("/") }.values.forEach { $0.stop() }
            self.scheduleDeactivate()
            call.resolve()
        }
    }

    // MARK: - AVAudioPlayerDelegate

    public func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { self.scheduleDeactivate() }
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
        player.delegate = self
        player.prepareToPlay()
        players[id] = player
        return player
    }

    private func applyCategory() {
        let session = AVAudioSession.sharedInstance()
        do {
            if duck {
                // ducking is only possible with the playback category (also plays in Silent mode)
                try session.setCategory(.playback, mode: .default, options: [.mixWithOthers, .duckOthers])
            } else if silent {
                try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            } else {
                // mixes with other apps and follows the Silent switch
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

    /// With ducking, the session is released shortly after the last cue so the music comes back to full volume.
    private func scheduleDeactivate() {
        guard duck else { return }
        deactivateWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self = self, self.sessionActive,
                  !self.players.values.contains(where: { $0.isPlaying }) else { return }
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            self.sessionActive = false
        }
        deactivateWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    @objc private func onInterruption(_ notification: Notification) {
        DispatchQueue.main.async { self.sessionActive = false }
    }
}
