import Foundation

@main
@MainActor
struct SpokenLineTests {
    static var failures = 0

    static func expect(_ condition: Bool, _ label: String) {
        if !condition {
            print("FAIL: \(label)")
            failures += 1
        }
    }

    static func range(of word: String, in text: String) -> NSRange {
        (text as NSString).range(of: word)
    }

    static func main() {
        let text = "Hello there. The quick fox jumps! Last one"

        let first = SpokenLine(word: range(of: "Hello", in: text), in: text)
        expect(first?.before == "", "first word has nothing before it")
        expect(first?.word == "Hello", "first word is the word")
        expect(first?.after == "there.", "the line stops at its own sentence")
        expect(first?.fraction == 0, "the first word starts at zero")

        let middle = SpokenLine(word: range(of: "fox", in: text), in: text)
        expect(middle?.before == "The quick ", "a middle word keeps its sentence's start")
        expect(middle?.after == "jumps!", "a middle word keeps its sentence's end")
        let fraction = middle?.fraction ?? 0
        expect(fraction > 0.4 && fraction < 0.6, "the fraction counts the whole text")

        let last = SpokenLine(word: range(of: "one", in: text), in: text)
        expect(last?.before == "Last ", "an unpunctuated last sentence is still a sentence")
        expect(last?.after == "", "the last word has nothing after it")

        let emoji = "Hi 👋 friend. Bye"
        let wide = SpokenLine(word: range(of: "friend", in: emoji), in: emoji)
        expect(wide?.word == "friend", "UTF-16 ranges survive a wide character")

        expect(SpokenLine(word: NSRange(location: 40, length: 9), in: text) == nil,
            "a range past the text is refused")
        expect(SpokenLine(word: NSRange(location: NSNotFound, length: 0), in: text) == nil,
            "NSNotFound is refused")

        if failures > 0 {
            print("\(failures) tests failed")
            exit(1)
        }
        print("spoken-line-test passed")
    }
}
