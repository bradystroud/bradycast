import Foundation

/// The sentence being read, split around the word being spoken, so a long paste shows one line.
struct SpokenLine: Equatable, Sendable {
    let before: String
    let word: String
    let after: String
    /// How far through the whole text the word starts, from 0 to 1.
    let fraction: Double

    /// `range` is the synthesizer's, which counts UTF-16 units of `text`.
    init?(word range: NSRange, in text: String) {
        let whole = text as NSString
        guard range.location != NSNotFound, NSMaxRange(range) <= whole.length else { return nil }
        var sentence = NSRange(location: 0, length: whole.length)
        whole.enumerateSubstrings(
            in: sentence, options: [.bySentences, .substringNotRequired]
        ) { _, substring, enclosing, stop in
            guard NSLocationInRange(range.location, enclosing) else { return }
            sentence = substring
            stop.pointee = true
        }
        let start = min(max(range.location, sentence.location), NSMaxRange(sentence))
        let end = max(min(NSMaxRange(range), NSMaxRange(sentence)), start)
        before = whole.substring(
            with: NSRange(location: sentence.location, length: start - sentence.location))
        word = whole.substring(with: NSRange(location: start, length: end - start))
        after = whole.substring(with: NSRange(location: end, length: NSMaxRange(sentence) - end))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        fraction = whole.length == 0 ? 0 : Double(range.location) / Double(whole.length)
    }
}
