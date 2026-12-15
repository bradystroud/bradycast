import AppKit
import SwiftUI

/// Owns the rear view mirror: one window, reused, and the camera runs only while it is up.
@MainActor
@Observable
final class RearViewMirrorCoordinator {
    private(set) var feed: CameraSession.Feed = .noCamera
    private(set) var intruders: [CGRect] = []
    private(set) var isAlerting = false
    /// Remembered for the launch: off keeps the mirror quiet when you expect company.
    var watching = true {
        didSet { if !watching { lowerAlarm() } }
    }

    @ObservationIgnored private let camera = MirrorCamera()
    @ObservationIgnored private var window: RearViewMirrorWindow?
    @ObservationIgnored private var alarm = IntruderAlarm()
    /// Held across the camera warm-up too, so a repeated chord cannot open it twice.
    @ObservationIgnored private var opening = false

    var isOpen: Bool { window?.isVisible == true }

    init() {
        camera.onScene = { [weak self] scene in self?.observe(scene) }
    }

    func toggle() async {
        if isOpen {
            close()
        } else {
            await show()
        }
    }

    func show() async {
        guard !opening, !isOpen else { return }
        opening = true
        defer { opening = false }
        feed = await camera.start()
        let window = window ?? makeWindow()
        self.window = window
        window.alphaValue = 1
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }

    func close() {
        guard let window, window.isVisible else { return }
        lowerAlarm()
        window.orderOutAnimated { [weak self] in
            // Unless the mirror was opened again during the close.
            guard let self, !opening, !isOpen else { return }
            camera.stop()
        }
    }

    private func observe(_ scene: MirrorScene) {
        // A detection that finishes after the close must not raise a hidden window.
        guard isOpen, watching else { return }
        intruders = scene.others
        alarm.observe(intruders: !scene.others.isEmpty, at: .now)
        guard alarm.isRaised != isAlerting else { return }
        isAlerting = alarm.isRaised
        if isAlerting { window?.grow() } else { window?.shrink() }
    }

    private func lowerAlarm() {
        alarm.reset()
        intruders = []
        guard isAlerting else { return }
        isAlerting = false
        window?.shrink()
    }

    private func makeWindow() -> RearViewMirrorWindow {
        let hosting = NSHostingView(rootView: RearViewMirrorView(coordinator: self).motionScope())
        let window = RearViewMirrorWindow(content: hosting)
        window.onClose = { [weak self] in self?.close() }
        window.restoreOrPlaceTopRight()
        return window
    }
}
