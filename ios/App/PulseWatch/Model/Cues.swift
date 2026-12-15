import Foundation
import WatchKit
import AVFoundation

/// Haptics on the wrist for every cue, and the coach's voice when Bluetooth headphones are connected.
final class Cues {
    private var players: [String: AVAudioPlayer] = [:]
    private var sessionReady = false
    var voice = true
    var coach = "mike"

    func play(_ cue: Cue) {
        let device = WKInterfaceDevice.current()
        switch cue {
        case .prep: device.play(.click); say("ready")
        case .work: device.play(.start); say("go")
        case .lastRound: device.play(.notification); say("lastround")
        case .rest: device.play(.stop); say("break")
        case .blockRest: device.play(.stop); say("blockrest")
        case .cool: device.play(.stop); say("cool")
        case .count(let n): device.play(.click); say(["", "one", "two", "three"][max(0, min(3, n))])
        case .half: device.play(.directionUp); say("half")
        case .done: device.play(.success); say("done")
        }
    }

    /// Set up the audio session (mixes with music, lowers it during a cue) and load the coach's clips.
    func prepare() {
        if !sessionReady {
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.duckOthers])
            sessionReady = true
        }
        for k in ["ready", "go", "lastround", "break", "blockrest", "cool", "one", "two", "three", "half", "done"] { _ = player(k) }
    }

    /// Headphones or speakers paired over Bluetooth: the watch speaker stays silent, the wrist taps are enough.
    static var bluetoothOutput: Bool {
        AVAudioSession.sharedInstance().currentRoute.outputs.contains {
            [.bluetoothA2DP, .bluetoothLE, .bluetoothHFP].contains($0.portType)
        }
    }

    private func say(_ key: String) {
        guard voice, Cues.bluetoothOutput, let p = player(key) else { return }
        try? AVAudioSession.sharedInstance().setActive(true)
        p.currentTime = 0
        p.play()
    }

    private func player(_ key: String) -> AVAudioPlayer? {
        let id = "\(coach)/\(key)"
        if let p = players[id] { return p }
        guard let url = Bundle.main.url(forResource: key, withExtension: "m4a", subdirectory: "Sounds/\(coach)"),
              let p = try? AVAudioPlayer(contentsOf: url) else { return nil }
        p.prepareToPlay()
        players[id] = p
        return p
    }

    func finish() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
