import UIKit
import AVFoundation
import Capacitor
import MediaPlayer

/// Bridge view controller (set in Main.storyboard) that registers the app's own native plugin.
class MainViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        bridge?.registerPluginInstance(PulseAudioPlugin())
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
        CAPPluginMethod(name: "systemVolume", returnType: CAPPluginReturnPromise)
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

    /// systemVolume({ value?: 0...1 }) -> { value }
    /// iOS gives no app access to the volume of another app (Spotify, YouTube Music...): the music slider sets the
    /// iPhone's overall output volume, through the slider of an MPVolumeView (the only public way). The view is only
    /// attached while a change is applied, so the system volume indicator keeps working for the hardware buttons.
    private var volumeView: MPVolumeView?
    private var volumeDetach: DispatchWorkItem?
    @objc func systemVolume(_ call: CAPPluginCall) {
        let value = call.getDouble("value")
        DispatchQueue.main.async {
            guard let value = value else {
                call.resolve(["value": AVAudioSession.sharedInstance().outputVolume])
                return
            }
            let target = Float(max(0, min(1, value)))
            let view = self.volumeView ?? MPVolumeView(frame: CGRect(x: -2000, y: -2000, width: 10, height: 10))
            self.volumeView = view
            if view.superview == nil, let host = self.bridge?.viewController?.view {
                view.alpha = 0.01
                host.addSubview(view)
            }
            self.volumeDetach?.cancel()
            // the slider appears a moment after the view is attached
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                if let slider = view.subviews.compactMap({ $0 as? UISlider }).first {
                    slider.setValue(target, animated: false)
                    slider.sendActions(for: .valueChanged)
                }
                call.resolve(["value": target])
            }
            let detach = DispatchWorkItem { [weak view] in view?.removeFromSuperview() }
            self.volumeDetach = detach
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: detach)
        }
    }

    /// configure({ silent: Bool })
    @objc func configure(_ call: CAPPluginCall) {
        let silent = call.getBool("silent") ?? false
        DispatchQueue.main.async {
            if !self.configured || silent != self.silent {
                self.silent = silent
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

    /// Both categories mix with other apps: the music is never paused nor lowered.
    private func applyCategory() {
        let session = AVAudioSession.sharedInstance()
        do {
            if silent {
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
