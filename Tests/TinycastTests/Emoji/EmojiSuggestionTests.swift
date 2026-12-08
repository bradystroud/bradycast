import Foundation
import Testing

@testable import Tinycast

@MainActor
struct EmojiSuggestionTests {
    private func resolver() async -> (String) -> String? {
        let index = EmojiIndex()
        await index.load()
        return { index.entry(for: $0)?.glyph }
    }

    @Test func bareTonedAndJoinedSpellingsResolveToCatalogGlyphs() async {
        let glyphs = EmojiSuggestion.glyphs(in: ["🛠", "❤‍🔥", "👩🏽‍💻", "🏳‍🌈"], resolve: await resolver())
        #expect(glyphs == ["🛠️", "❤️‍🔥", "👩‍💻", "🏳️‍🌈"])
    }

    @Test func textAndRepeatsDropAndAStringOfSeveralEmojiSplits() async {
        let glyphs = EmojiSuggestion.glyphs(in: ["🚀🚀", "rocket", "🚀", "💰"], resolve: await resolver())
        #expect(glyphs == ["🚀", "💰"])
    }

    @Test func suggestionsStopAtTheMaximumCount() async {
        let glyphs = EmojiSuggestion.glyphs(in: ["😀😃😄😁😆😅🤣😂🙂🙃😉😊"], resolve: await resolver())
        #expect(glyphs.count == EmojiSuggestion.maximumCount)
    }

    @Test func theKeyFoldsCaseAndSpacing() {
        #expect(EmojiSuggestion.key("  Elon   MUSK ") == "elon musk")
    }
}
