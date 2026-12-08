import Foundation
import Testing

@testable import Tinycast

struct SpokenLineTests {
    private let text = "Hello there. The quick fox jumps! Last one"

    private func line(_ word: String, in text: String) -> SpokenLine? {
        SpokenLine(word: (text as NSString).range(of: word), in: text)
    }

    @Test func theFirstWordStartsItsOwnSentence() {
        let first = line("Hello", in: text)
        #expect(first?.before == "")
        #expect(first?.word == "Hello")
        #expect(first?.after == "there.")
        #expect(first?.fraction == 0)
    }

    @Test func aMiddleWordKeepsItsSentenceAndCountsTheWholeText() {
        let middle = line("fox", in: text)
        #expect(middle?.before == "The quick ")
        #expect(middle?.after == "jumps!")
        let fraction = middle?.fraction ?? 0
        #expect(fraction > 0.4 && fraction < 0.6)
    }

    @Test func anUnpunctuatedLastSentenceIsStillASentence() {
        let last = line("one", in: text)
        #expect(last?.before == "Last ")
        #expect(last?.after == "")
    }

    @Test func utf16RangesSurviveAWideCharacter() {
        #expect(line("friend", in: "Hi 👋 friend. Bye")?.word == "friend")
    }

    @Test(arguments: [NSRange(location: 40, length: 9), NSRange(location: NSNotFound, length: 0)])
    func anOutOfBoundsRangeIsRefused(_ range: NSRange) {
        #expect(SpokenLine(word: range, in: text) == nil)
    }
}
