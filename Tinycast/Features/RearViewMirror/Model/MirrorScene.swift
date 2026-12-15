import CoreGraphics
import Foundation

/// In Vision's normalised, bottom-left rects: the largest person is you, the rest are behind you.
struct MirrorScene: Equatable, Sendable {
    var me: CGRect?
    var others: [CGRect]

    static let empty = MirrorScene(me: nil, others: [])

    /// Smaller than this is a poster or noise, not someone close enough to read your screen.
    static let minimumArea: CGFloat = 0.002

    /// A body counts as its own person only when no face sits inside it: a face is the better box.
    init(faces: [CGRect], bodies: [CGRect], minimumArea: CGFloat = Self.minimumArea) {
        let facelessBodies = bodies.filter { body in
            !faces.contains { body.contains(CGPoint(x: $0.midX, y: $0.midY)) }
        }
        let people = (faces + facelessBodies)
            .filter { $0.width * $0.height >= minimumArea }
            .sorted { $0.width * $0.height > $1.width * $1.height }
        self.init(me: people.first, others: Array(people.dropFirst()))
    }

    init(me: CGRect?, others: [CGRect]) {
        self.me = me
        self.others = others
    }
}

/// Raises once someone stays behind you for a moment, and lowers once they have been gone a while.
struct IntruderAlarm: Sendable {
    var raiseAfter: TimeInterval = 0.5
    var clearAfter: TimeInterval = 3
    private(set) var isRaised = false
    private var firstSeen: Date?
    private var lastSeen: Date?

    init(raiseAfter: TimeInterval = 0.5, clearAfter: TimeInterval = 3) {
        self.raiseAfter = raiseAfter
        self.clearAfter = clearAfter
    }

    mutating func observe(intruders: Bool, at now: Date) {
        if intruders {
            lastSeen = now
            let first = firstSeen ?? now
            firstSeen = first
            if now.timeIntervalSince(first) >= raiseAfter { isRaised = true }
        } else {
            firstSeen = nil
            guard isRaised, let lastSeen else { return }
            if now.timeIntervalSince(lastSeen) >= clearAfter { isRaised = false }
        }
    }

    mutating func reset() {
        self = IntruderAlarm(raiseAfter: raiseAfter, clearAfter: clearAfter)
    }
}
