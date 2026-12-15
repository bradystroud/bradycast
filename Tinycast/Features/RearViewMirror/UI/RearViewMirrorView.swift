import AVFoundation
import SwiftUI

struct RearViewMirrorView: View {
    @Bindable var coordinator: RearViewMirrorCoordinator
    @State private var hovering = false

    var body: some View {
        stage
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black)
            .overlay { if coordinator.isAlerting { AlertBorder() } }
            .overlay(alignment: .topTrailing) {
                if hovering { controls }
            }
            .onHover { hovering = $0 }
            .ignoresSafeArea()
    }

    @ViewBuilder private var stage: some View {
        if case .live(let capture) = coordinator.feed {
            MirrorFeed(session: capture, intruders: coordinator.intruders)
        } else {
            CameraStage(feed: coordinator.feed)
        }
    }

    private var controls: some View {
        HStack(spacing: Theme.Spacing.sm) {
            MirrorControl(
                symbol: coordinator.watching ? "bell.fill" : "bell.slash.fill",
                help: LocalizedStringResource("Alert When Someone Is Behind You", table: "Bradycast")
            ) {
                coordinator.watching.toggle()
            }
            MirrorControl(symbol: "xmark", help: "Close") { coordinator.close() }
        }
        .padding(Theme.Spacing.md)
    }
}

private struct MirrorControl: View {
    let symbol: String
    let help: LocalizedStringResource
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(.black.opacity(0.55), in: Circle())
        }
        .buttonStyle(.plain)
        .help(Text(help))
    }
}

/// Pulses while Motion is on, and holds steady red when it is off.
private struct AlertBorder: View {
    var body: some View {
        if Motion.isEnabled {
            border.phaseAnimator([1.0, 0.25]) { view, opacity in
                view.opacity(opacity)
            } animation: { _ in .easeInOut(duration: 0.4) }
        } else {
            border
        }
    }

    private var border: some View {
        Rectangle()
            .strokeBorder(Theme.Colors.destructive, lineWidth: 6)
            .allowsHitTesting(false)
    }
}

/// The mirrored preview, with a red box drawn over each person behind you.
private struct MirrorFeed: NSViewRepresentable {
    let session: AVCaptureSession
    let intruders: [CGRect]

    func makeNSView(context: Context) -> NSView {
        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        let boxes = CAShapeLayer()
        boxes.fillColor = nil
        boxes.strokeColor = NSColor.systemRed.cgColor
        boxes.lineWidth = 3
        preview.addSublayer(boxes)
        let view = NSView()
        // Layer-hosting, not layer-backed: set before `wantsLayer`, so AppKit never replaces it.
        view.layer = preview
        view.wantsLayer = true
        context.coordinator.boxes = boxes
        mirror(preview)
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        guard let preview = view.layer as? AVCaptureVideoPreviewLayer,
            let boxes = context.coordinator.boxes
        else { return }
        if preview.session !== session { preview.session = session }
        mirror(preview)
        let path = CGMutablePath()
        for rect in intruders {
            // Vision's origin is the bottom left; the metadata space the layer converts is top left.
            let metadata = CGRect(
                x: rect.minX, y: 1 - rect.maxY, width: rect.width, height: rect.height)
            let box = preview.layerRectConverted(fromMetadataOutputRect: metadata)
            path.addRoundedRect(in: box.insetBy(dx: -6, dy: -6), cornerWidth: 6, cornerHeight: 6)
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        boxes.frame = preview.bounds
        boxes.path = path
        CATransaction.commit()
    }

    func makeCoordinator() -> Holder { Holder() }

    final class Holder {
        var boxes: CAShapeLayer?
    }

    private func mirror(_ preview: AVCaptureVideoPreviewLayer) {
        guard let connection = preview.connection, connection.isVideoMirroringSupported else {
            return
        }
        connection.automaticallyAdjustsVideoMirroring = false
        connection.isVideoMirrored = true
    }
}
