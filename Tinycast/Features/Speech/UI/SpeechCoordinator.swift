import Foundation

/// Speak Text's action surface: open the screen, and start, pause or stop the reading.
@MainActor
final class SpeechCoordinator {
    private let session: SpeechSession
    private let paletteCoordinator: PaletteCoordinator

    init(session: SpeechSession, paletteCoordinator: PaletteCoordinator) {
        self.session = session
        self.paletteCoordinator = paletteCoordinator
    }

    func show() {
        paletteCoordinator.togglePalette(mode: .speech)
    }

    func speak(_ text: String) {
        session.speak(text)
    }

    func togglePause() {
        session.togglePause()
    }

    func stop() {
        session.stop()
    }
}
