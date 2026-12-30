import AVFoundation
import Observation

/// Says a word in the iPhone's own voice. Works with no internet.
@MainActor
@Observable
final class Speaker: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = Speaker()
    @ObservationIgnored private let voice = AVSpeechSynthesizer()
    /// How many words have been said to the end.
    private(set) var finished = 0

    /// iOS can take seconds, on a slow iPhone even a minute, to get the sound ready, and the screen would stand still for as long. So that
    /// happens here, one after the other.
    private nonisolated static let sound = DispatchQueue(label: "sound", qos: .userInitiated)
    /// Counts the taps, so that only the last word is said when several are asked for while the sound gets ready.
    @ObservationIgnored private var asked = 0
    @ObservationIgnored private var isWaiting = false

    var isSpeaking: Bool { isWaiting || voice.isSpeaking }

    override private init() {
        super.init()
        voice.delegate = self
    }

    func say(_ word: String) {
        voice.stopSpeaking(at: .immediate)
        asked += 1
        isWaiting = true
        let mine = asked
        Task {
            await withCheckedContinuation { ready in
                Self.sound.async {
                    // A tap on the speaker should be heard even with the ring switch off. Music dips, then comes back.
                    let session = AVAudioSession.sharedInstance()
                    try? session.setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
                    try? session.setActive(true)
                    ready.resume()
                }
            }
            guard mine == asked else { return }
            isWaiting = false
            speak(word)
        }
    }

    private func speak(_ word: String) {
        let speech = AVSpeechUtterance(string: word)
        speech.voice = AVSpeechSynthesisVoice(language: "en-US")
        speech.rate = AVSpeechUtteranceDefaultSpeechRate * 0.85
        voice.speak(speech)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            finished += 1
            // Not when the next word has already asked for the sound.
            guard !isSpeaking else { return }
            Self.sound.async { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
        }
    }
}
