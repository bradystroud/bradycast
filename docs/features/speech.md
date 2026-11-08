# Speak Text

A Bradycast-only feature. `Speak Text` opens the speech screen (`.speech`); the search field is the
text to read, so a paste is the whole setup. ↵ reads it aloud with `AVSpeechSynthesizer`, ⌘↵ pauses
or resumes, and ↵ again stops. `Stop Speaking` is a separate command, so a hotkey can stop a reading
without opening the palette.

## Invariants

- **The voice is the user's, never ours.** Each utterance sets `prefersAssistiveTechnologySettings`,
  so the voice and rate come from System Settings › Accessibility › Spoken Content. There is no voice
  setting to keep in step with it.
- **A reading outlives the palette.** Hiding the palette, Escape and switching screens leave the
  reading running; only ↵ on the screen that shows it, `Stop Speaking` or the end of the text stop it.
  Reopening the palette restores the screen, so the progress is one hotkey away.
- **`SpeechSession` is the only owner of the synthesizer**, and it lives on `AppCore`. A stopped
  utterance's late delegate callbacks are matched against the current one and dropped, so they never
  end or move the reading that replaced it.
- **The screen shows one sentence, not the paste.** `SpokenLine` cuts the sentence holding the spoken
  word out of the text, so a long article reads as one line with its word lit and a progress bar.
  `spoken-line-test` covers its UTF-16 ranges.
- **Fork text lives in `Resources/Bradycast.xcstrings`**, read with `table: "Bradycast"`, so it never
  conflicts with upstream's `Localizable.xcstrings`. Translate all eight languages there too.

## Layout

| Path                            | Role                                                     |
| ------------------------------- | -------------------------------------------------------- |
| `Model/SpokenLine.swift`        | The sentence around the spoken word, and the progress    |
| `Service/SpeechSession.swift`   | The synthesizer, its delegate and the current reading    |
| `UI/SpeechCoordinator.swift`    | Open the screen, speak, pause and stop                   |
| `UI/SpeechScreen.swift`         | The palette screen: the paste preview and the live line  |
