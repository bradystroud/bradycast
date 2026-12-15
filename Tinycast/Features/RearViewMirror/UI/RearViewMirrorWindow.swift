import AppKit
import Carbon.HIToolbox

/// A floating, resizable camera window that stays up and fades back while you work elsewhere.
final class RearViewMirrorWindow: NSPanel, AnimatedPanel {
    var onClose: (() -> Void)?

    private static let frameName = "RearViewMirror"
    private static let defaultSize = NSSize(width: 320, height: 180)
    private static let unfocusedAlpha: CGFloat = 0.55
    /// How much of the screen's width an alert takes, so the person behind you is plain to see.
    private static let alertWidthShare: CGFloat = 0.45

    /// Where it sat before an alert grew it, and where it goes back to.
    private var restingFrame: NSRect?

    init(content: NSView) {
        super.init(
            contentRect: NSRect(origin: .zero, size: Self.defaultSize),
            styleMask: [.titled, .resizable, .fullSizeContentView, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        level = .floating
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isMovableByWindowBackground = true
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            standardWindowButton(button)?.isHidden = true
        }
        backgroundColor = .black
        hasShadow = true
        contentAspectRatio = Self.defaultSize
        contentMinSize = NSSize(width: 160, height: 90)
        followMotion()
        isReleasedWhenClosed = false
        isRestorable = false
        contentView = content
    }

    /// Where it was left last launch, or the top-right corner of the screen under the cursor.
    func restoreOrPlaceTopRight() {
        if !setFrameUsingName(Self.frameName),
            let visible = NSScreen.underCursor?.visibleFrame
        {
            let inset: CGFloat = 24
            setFrameOrigin(
                NSPoint(
                    x: visible.maxX - frame.width - inset,
                    y: visible.maxY - frame.height - inset))
        }
        setFrameAutosaveName(Self.frameName)
    }

    /// Grows about its own centre and stays on its screen; the grown frame is never autosaved.
    func grow() {
        guard restingFrame == nil, let visible = (screen ?? NSScreen.main)?.visibleFrame else {
            return
        }
        restingFrame = frame
        setFrameAutosaveName("")
        let width = max(frame.width, visible.width * Self.alertWidthShare)
        let height = width * Self.defaultSize.height / Self.defaultSize.width
        var grown = NSRect(
            x: frame.midX - width / 2, y: frame.midY - height / 2, width: width, height: height)
        grown.origin.x = min(max(grown.minX, visible.minX), visible.maxX - width)
        grown.origin.y = min(max(grown.minY, visible.minY), visible.maxY - height)
        alphaValue = 1
        orderFrontRegardless()
        setFrame(grown, display: true, animate: Motion.isEnabled)
    }

    func shrink() {
        guard let restingFrame else { return }
        self.restingFrame = nil
        setFrame(restingFrame, display: true, animate: Motion.isEnabled && isVisible)
        setFrameAutosaveName(Self.frameName)
        if !isKeyWindow { animator().alphaValue = Self.unfocusedAlpha }
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, Int(event.keyCode) == kVK_Escape, let onClose {
            onClose()
            return
        }
        super.sendEvent(event)
    }

    override func becomeKey() {
        super.becomeKey()
        animator().alphaValue = 1
    }

    /// An alert stays fully opaque until it clears.
    override func resignKey() {
        super.resignKey()
        guard restingFrame == nil else { return }
        animator().alphaValue = Self.unfocusedAlpha
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
