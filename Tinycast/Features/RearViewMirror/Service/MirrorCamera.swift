import AVFoundation
import Vision

/// The mirror's own capture session: a preview plus a few frames a second for people detection.
@MainActor
final class MirrorCamera {
    private var capture: AVCaptureSession?
    private var detector: PeopleDetector?

    /// Called on main with every finished detection, while the session runs.
    var onScene: ((MirrorScene) -> Void)?

    /// Blocking on `startRunning` is the point: the first frame is video, not black.
    func start() async -> CameraSession.Feed {
        var access = Permissions.cameraAccess()
        if access == .notDetermined {
            _ = await Permissions.requestCameraAccess()
            access = Permissions.cameraAccess()
        }
        guard access == .granted else { return .denied }
        guard let capture = capture ?? configure() else { return .noCamera }
        self.capture = capture
        guard !capture.isRunning else { return .live(capture) }
        let box = MirrorCaptureBox(session: capture)
        await Task.detached { box.session.startRunning() }.value
        return .live(capture)
    }

    func stop() {
        guard let capture else { return }
        self.capture = nil
        detector = nil
        let box = MirrorCaptureBox(session: capture)
        Task.detached { box.session.stopRunning() }
    }

    private func configure() -> AVCaptureSession? {
        guard let device = AVCaptureDevice.default(for: .video),
            let input = try? AVCaptureDeviceInput(device: device)
        else { return nil }
        let capture = AVCaptureSession()
        capture.sessionPreset = .high
        guard capture.canAddInput(input) else { return nil }
        capture.addInput(input)
        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        // The preview keeps full quality; Vision needs far fewer pixels to find a face.
        output.videoSettings = [
            kCVPixelBufferWidthKey as String: 640,
            kCVPixelBufferHeightKey as String: 360,
        ]
        guard capture.canAddOutput(output) else { return capture }
        capture.addOutput(output)
        let detector = PeopleDetector { [weak self] scene in self?.onScene?(scene) }
        output.setSampleBufferDelegate(detector, queue: detector.queue)
        self.detector = detector
        return capture
    }
}

/// Confined to this file: those calls are all that touch capture objects off main.
private struct MirrorCaptureBox: @unchecked Sendable {
    let session: AVCaptureSession
}

/// A pixel buffer is not `Sendable`, but the detector holds the one frame it is working on alone.
private struct Frame: @unchecked Sendable {
    let pixels: CVPixelBuffer
}

/// Unchecked because `busy` and `lastStart` are only touched on `queue`.
private final class PeopleDetector: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate,
    @unchecked Sendable
{
    let queue = DispatchQueue(label: "com.bradycast.rear-view-mirror.detection")
    private static let interval: TimeInterval = 0.2
    private let deliver: @MainActor (MirrorScene) -> Void
    private var busy = false
    private var lastStart: TimeInterval = -.infinity

    init(deliver: @escaping @MainActor (MirrorScene) -> Void) {
        self.deliver = deliver
    }

    func captureOutput(
        _ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        let now = sampleBuffer.presentationTimeStamp.seconds
        guard !busy, now - lastStart >= Self.interval, let pixels = sampleBuffer.imageBuffer
        else { return }
        busy = true
        lastStart = now
        let frame = Frame(pixels: pixels)
        Task.detached { [weak self] in
            let scene = await Self.detect(in: frame)
            guard let self else { return }
            await deliver(scene)
            queue.async { self.busy = false }
        }
    }

    private static func detect(in frame: Frame) async -> MirrorScene {
        var upperBodies = DetectHumanRectanglesRequest()
        upperBodies.upperBodyOnly = true
        let bodyRequest = upperBodies
        async let faces = try? DetectFaceRectanglesRequest().perform(on: frame.pixels)
        async let bodies = try? bodyRequest.perform(on: frame.pixels)
        return MirrorScene(
            faces: (await faces ?? []).map(\.boundingBox.cgRect),
            bodies: (await bodies ?? []).map(\.boundingBox.cgRect))
    }
}
