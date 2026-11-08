import SwiftUI

/// The search field is the text to read; ↵ reads it aloud, and the reading outlives the palette.
struct SpeechScreen: PaletteScreen {
    struct Row: Identifiable {
        var id: Int { 0 }
    }

    let session: SpeechSession
    let core: AppCore
    let vm: PaletteState

    private var text: String { vm.query.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// True while the field still holds what is being read, so ↵ stops it rather than restarting.
    private var readsField: Bool {
        guard let reading = session.reading else { return false }
        return text.isEmpty || reading.text == text
    }

    var rows: [Row] { text.isEmpty && session.reading == nil ? [] : [Row()] }

    var primaryActionTitle: String {
        readsField
            ? String(localized: "Stop Speaking", table: "Bradycast")
            : String(localized: "Speak", table: "Bradycast")
    }

    func actions(at selection: Int) -> PopoverMenuContent? {
        var items = [
            PopoverMenuItem(
                title: primaryActionTitle, systemImage: readsField ? "stop.fill" : "speaker.wave.2",
                shortcut: "↵"
            ) { activate(at: selection) }
        ]
        if let reading = session.reading {
            items.append(
                PopoverMenuItem(
                    title: reading.isPaused
                        ? String(localized: "Resume", table: "Bradycast")
                        : String(localized: "Pause", table: "Bradycast"),
                    systemImage: reading.isPaused ? "play.fill" : "pause.fill", shortcut: "⌘↵"
                ) { core.speechCoordinator.togglePause() })
        }
        return PopoverMenuContent(
            header: String(localized: "Speak Text", table: "Bradycast"), items: items)
    }

    func activate(at selection: Int) {
        if readsField {
            core.speechCoordinator.stop()
        } else {
            core.speechCoordinator.speak(text)
        }
    }

    func secondary(at selection: Int) -> Bool {
        guard session.reading != nil else { return false }
        core.speechCoordinator.togglePause()
        return true
    }

    func body(selection: Int, scroll: ScrollIntent) -> AnyView {
        if let reading = session.reading, readsField {
            return AnyView(SpokenLineView(reading: reading))
        }
        if text.isEmpty {
            return AnyView(
                EmptyResults(
                    text: String(localized: "Paste text to read it aloud", table: "Bradycast"),
                    detail: String(
                        localized: "The voice is the one set in Accessibility › Spoken Content.",
                        table: "Bradycast"),
                    systemImage: "speaker.wave.2"))
        }
        return AnyView(SpeechPreview(text: text))
    }
}

/// What ↵ will read, in full: the single-line search field shows only the end of a long paste.
private struct SpeechPreview: View {
    @Environment(\.metrics) private var metrics
    let text: String

    var body: some View {
        ScrollView {
            Text(text)
                .font(metrics.typography.rowTitle)
                .foregroundStyle(Theme.Colors.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
                .padding(.horizontal, metrics.spacing.xxl)
                .padding(.vertical, metrics.spacing.md)
                .hideNativeScrollers()
        }
        .edgeDissolve()
        .thinScrollbar()
    }
}

private struct SpokenLineView: View {
    @Environment(\.metrics) private var metrics
    let reading: SpeechSession.Reading

    private var sentence: AttributedString {
        guard let line = reading.line else { return AttributedString(reading.text) }
        var before = AttributedString(line.before)
        before.foregroundColor = Theme.Colors.textSecondary
        var word = AttributedString(line.word)
        word.foregroundColor = Theme.Colors.textPrimary
        var after = AttributedString(line.after)
        after.foregroundColor = Theme.Colors.textTertiary
        return before + word + after
    }

    var body: some View {
        VStack(alignment: .leading, spacing: metrics.spacing.lg) {
            Text(sentence)
                .font(metrics.typography.panelTitle)
                .lineLimit(6)
                .frame(maxWidth: .infinity, alignment: .leading)
            ProgressView(value: reading.line?.fraction ?? 0)
                .progressViewStyle(.linear)
            Label(
                reading.isPaused
                    ? String(localized: "Paused", table: "Bradycast")
                    : String(localized: "Speaking…", table: "Bradycast"),
                systemImage: reading.isPaused ? "pause.fill" : "speaker.wave.2.fill"
            )
            .font(metrics.typography.rowTrailing)
            .foregroundStyle(Theme.Colors.textSecondary)
            .symbolEffect(.variableColor.iterative, isActive: !reading.isPaused)
        }
        .padding(.horizontal, metrics.spacing.xxl)
        .padding(.vertical, metrics.spacing.xl)
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
