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

    var isSpeaking: Bool { voice.isSpeaking }

    override private init() {
        super.init()
        voice.delegate = self
    }

    func say(_ word: String) {
        // A tap on the speaker should be heard even with the ring switch off. Music dips, then comes back.
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
        try? session.setActive(true)
        voice.stopSpeaking(at: .immediate)
        let speech = AVSpeechUtterance(string: word)
        speech.voice = AVSpeechSynthesisVoice(language: "en-US")
        speech.rate = AVSpeechUtteranceDefaultSpeechRate * 0.85
        voice.speak(speech)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        Task { @MainActor in finished += 1 }
    }
}
