import AVFoundation

/// Speak Text's voice: one reading at a time, which keeps going after the palette hides.
@MainActor
@Observable
final class SpeechSession: NSObject, AVSpeechSynthesizerDelegate {
    struct Reading: Equatable {
        let text: String
        var line: SpokenLine?
        var isPaused = false
    }

    /// Nil when nothing is being read.
    private(set) var reading: Reading?
    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()
    /// Held past a stop, so a later utterance never reuses its address while its callbacks drain.
    @ObservationIgnored private var utterance: AVSpeechUtterance?
    @ObservationIgnored private var current: ObjectIdentifier?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        // The voice and rate the user chose in System Settings › Accessibility › Spoken Content.
        utterance.prefersAssistiveTechnologySettings = true
        self.utterance = utterance
        current = ObjectIdentifier(utterance)
        reading = Reading(text: text)
        synthesizer.speak(utterance)
    }

    func stop() {
        current = nil
        reading = nil
        synthesizer.stopSpeaking(at: .immediate)
    }

    func togglePause() {
        guard var reading else { return }
        if reading.isPaused {
            synthesizer.continueSpeaking()
        } else {
            synthesizer.pauseSpeaking(at: .word)
        }
        reading.isPaused.toggle()
        self.reading = reading
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange,
        utterance: AVSpeechUtterance
    ) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in self.reached(characterRange, in: id) }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance
    ) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in self.ended(id) }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance
    ) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in self.ended(id) }
    }

    private func reached(_ range: NSRange, in id: ObjectIdentifier) {
        guard id == current, var reading else { return }
        reading.line = SpokenLine(word: range, in: reading.text)
        self.reading = reading
    }

    private func ended(_ id: ObjectIdentifier) {
        guard id == current else { return }
        current = nil
        reading = nil
    }
}
