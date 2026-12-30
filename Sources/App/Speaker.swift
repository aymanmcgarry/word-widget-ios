import AVFoundation
import Observation
import os

/// Says a word in the iPhone's own voice. Works with no internet.
@MainActor
@Observable
final class Speaker: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = Speaker()
    /// How many words have been said to the end.
    private(set) var finished = 0
    /// From the tap until the word is over.
    @ObservationIgnored private(set) var isSpeaking = false

    /// Everything that has to do with sound happens here, one thing after the other. Getting the sound or the voice ready can take iOS
    /// seconds, and on the iPhone Duo's simulator looking up the voice never came back. On the main thread the whole app stood still.
    private nonisolated static let sound = DispatchQueue(label: "sound", qos: .userInitiated)
    /// Only used on the queue above.
    private nonisolated(unsafe) let voice = AVSpeechSynthesizer()
    /// Counts the taps, so that only the last word is said when several are asked for while the sound gets ready.
    private nonisolated let asked = OSAllocatedUnfairLock(initialState: 0)

    /// A word on its way, with the number of its tap.
    private final class Saying: AVSpeechUtterance { var tap = 0 }

    override private init() {
        super.init()
        voice.delegate = self
    }

    func say(_ word: String) {
        isSpeaking = true
        let tap = asked.withLock { $0 += 1; return $0 }
        Self.sound.async { [self] in
            guard tap == asked.withLock({ $0 }) else { return }
            // A tap on the speaker should be heard even with the ring switch off. Music dips, then comes back.
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
            try? session.setActive(true)
            voice.stopSpeaking(at: .immediate)
            let speech = Saying(string: word)
            speech.tap = tap
            speech.voice = AVSpeechSynthesisVoice(language: "en-US")
            speech.rate = AVSpeechUtteranceDefaultSpeechRate * 0.85
            voice.speak(speech)
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let tap = (utterance as? Saying)?.tap
        Task { @MainActor in
            finished += 1
            // Not when the next word has already asked for the sound.
            guard tap == asked.withLock({ $0 }) else { return }
            isSpeaking = false
            Self.sound.async { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
        }
    }
}
