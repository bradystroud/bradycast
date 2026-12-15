import CoreGraphics
import Foundation
import Testing

@testable import Tinycast

struct MirrorSceneTests {
    private let myFace = CGRect(x: 0.35, y: 0.3, width: 0.3, height: 0.4)
    private let myBody = CGRect(x: 0.1, y: 0, width: 0.8, height: 0.9)
    private let theirFace = CGRect(x: 0.75, y: 0.6, width: 0.08, height: 0.1)

    @Test func theLargestPersonIsMe() {
        let scene = MirrorScene(faces: [theirFace, myFace], bodies: [])
        #expect(scene.me == myFace)
        #expect(scene.others == [theirFace])
    }

    @Test func myBodyIsNotASecondPerson() {
        let scene = MirrorScene(faces: [myFace], bodies: [myBody])
        #expect(scene.others.isEmpty)
    }

    @Test func aBodyWithNoFaceIsSomeoneTurnedAway() {
        let turnedAway = CGRect(x: 0.02, y: 0.4, width: 0.12, height: 0.3)
        let scene = MirrorScene(faces: [myFace], bodies: [myBody, turnedAway])
        #expect(scene.others == [turnedAway])
    }

    @Test func aTinyDetectionIsIgnored() {
        let speck = CGRect(x: 0.9, y: 0.9, width: 0.01, height: 0.01)
        let scene = MirrorScene(faces: [myFace, speck], bodies: [])
        #expect(scene.others.isEmpty)
    }

    @Test func nobodyMeansNoOne() {
        let scene = MirrorScene(faces: [], bodies: [])
        #expect(scene == .empty)
    }
}
