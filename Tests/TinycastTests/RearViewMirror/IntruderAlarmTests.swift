import Foundation
import Testing

@testable import Tinycast

struct IntruderAlarmTests {
    private let start = Date(timeIntervalSinceReferenceDate: 0)

    @Test func aGlimpseDoesNotRaiseIt() {
        var alarm = IntruderAlarm(raiseAfter: 0.5, clearAfter: 3)
        alarm.observe(intruders: true, at: start)
        alarm.observe(intruders: false, at: start + 0.2)
        alarm.observe(intruders: true, at: start + 0.4)
        #expect(!alarm.isRaised)
    }

    @Test func someoneWhoStaysRaisesIt() {
        var alarm = IntruderAlarm(raiseAfter: 0.5, clearAfter: 3)
        alarm.observe(intruders: true, at: start)
        alarm.observe(intruders: true, at: start + 0.6)
        #expect(alarm.isRaised)
    }

    @Test func itHoldsThroughAShortGapAndClearsAfterALongOne() {
        var alarm = IntruderAlarm(raiseAfter: 0.5, clearAfter: 3)
        alarm.observe(intruders: true, at: start)
        alarm.observe(intruders: true, at: start + 1)
        alarm.observe(intruders: false, at: start + 2)
        #expect(alarm.isRaised)
        alarm.observe(intruders: false, at: start + 4.1)
        #expect(!alarm.isRaised)
    }
}
