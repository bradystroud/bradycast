# Bradycast

A personal build of [Tinycast](https://github.com/abue-ammar/tinycast), signed with Brady's
Developer ID instead of upstream's self-signed identity, and cut from reviewed stable tags instead
of the daily release stream.

The build identity is all in `Scripts/bradycast.sh`: the name, bundle id `com.bradycast.app`, and
the signing identity go on the `xcodebuild` line, the same way upstream's `release.yml` sets them per
channel. The bundle id goes in `TINYCAST_BUNDLE_IDENTIFIER`, which also gives the Dictation helper
its own `com.bradycast.app.dictation`, and `DICTATION_EXECUTABLE_NAME` names that helper
"Bradycast Dictation" to match the renamed source that looks it up.

The build runs from a copy in `build/src`, where `Scripts/bradycast-rebrand.py` renames every
user-visible "Tinycast" (Swift strings, `Info.plist` usage text, extension-runtime errors) to
"Bradycast". It renames the keys and every translation in `Resources/*.xcstrings` too, because
those catalogs supply the shown text, the permission prompts included, and a renamed Swift key
must still find its translations. The committed source keeps upstream's name, so the rename never conflicts. The
script's `FORK_EDITS` then credit Tinycast: About says this is a fork, links both repos and keeps
Abue Ammar's copyright, and Support stays "Support Tinycast", because its checkout pays him. The
`tinycast://` scheme keeps its name. If the script reports that an edit or rename matched
nothing, upstream moved that text: update the script.

The source carries five fork-only changes, kept small so a tag merge rarely conflicts. Their
user-visible text is in `Resources/Bradycast.xcstrings`, read with `table: "Bradycast"`, so it never
conflicts with upstream's catalog:

- **AI emoji search** — `Features/Emoji/Model/EmojiSuggestion.swift` and
  `Features/Emoji/Service/EmojiSuggester.swift` are new. The edits to upstream files are one line in
  `AppCore.swift`, the section in `EmojiGridView.swift`, the task in `EmojiScreen.swift`, the tests in
  `Tests/TinycastTests/Emoji/EmojiSuggestionTests.swift`, and
  `docs/features/emoji.md`. On a conflict in `Tinycast.xcodeproj`, take upstream's and run
  `xcodegen generate`.
- **Escape as a back button** — on a screen summoned by its own hotkey, Escape and the back
  chevron fall to the root search instead of closing, and the launcher hotkey shows or hides
  whatever screen is up. The edits are in `PaletteEscapeAction.swift`, `RootPaletteView.swift`,
  `PaletteCoordinator.swift`, two cases in `Tests/TinycastTests/Palette/PaletteEscapeTests.swift`
  and `docs/features/palette.md`.
- **Speak Text** — paste text into the Speak Text screen and ↵ reads it aloud with the Spoken
  Content voice. `Features/Speech/`, `Tests/TinycastTests/Speech/` and `docs/features/speech.md`
  are new. The edits to upstream files are one case in `PaletteMode.swift`, two commands in each
  `CommandID.swift` switch, the run cases in `LauncherCoordinator.swift`, the screen case in
  `RootPaletteView.swift`, two lines in `AppCore.swift` and the catalog line in `Scripts/check-localizations.js`.
- **Bigger camera** — `Theme.Size.cameraStage` is 720×405, not upstream's 560×315. On a
  conflict in `Theme.swift`, take upstream's file and set that one line again.
- **Upstream AI Chat features left out** — Brady does not want chat presets (#1796, `ff4fa05e`),
  the reasoning effort picker (#1830, `9df93751`) or custom request headers (#1680, `c3857b06`).
  The three commits are reverted on `main`. A later tag that changes the same AI files can conflict
  there: keep the reverted side, and drop any new code that only those features use.

`com.bradycast.app` lands on `ReleaseChannel.development`, so the app never checks GitHub for
updates. Updating is a deliberate step here, so run `Scripts/bradycast.sh update` about every week
or two. Upstream merges dozens of PRs a week, and a stale fork turns into a large, slow review.

## Branches

- `main` — the last reviewed upstream stable tag, plus this file, the script and `.gitignore`, and
  a fork note at the top of `AGENTS.md`.
- `upstream` remote — `abue-ammar/tinycast`. Never build from its `main`.

## Update

```sh
Scripts/bradycast.sh update            # fetch, list stable tags newer than the one on main
git log --oneline v0.11.19..v0.12.1  # read what changed; PR numbers link to upstream
Scripts/bradycast.sh update v0.12.1    # merge the tag
Scripts/bradycast.sh install           # build, sign, replace /Applications/Bradycast.app, relaunch
git push
```

Skip a tag if the diff touches `Features/Updates`, `Features/Extensions/Service`,
`Platform/KeychainSecretStore.swift`, the entitlements, `Features/CloudSync`,
`Features/Settings/Service`, `Platform/ProcessLink.swift`, `App/ProcessRole.swift`, `Config/`,
`project.yml` or `.github/workflows` without a reason you understand. Those are the trust boundaries.
Keep `TINYCAST_ENTITLEMENTS` and `TINYCAST_PROVISIONING_PROFILE` out of `Scripts/bradycast.sh`, so
iCloud Sync and push stay off. After a build, `codesign -d --entitlements -` must show no
`com.apple.developer.*` key.

### If upstream rewrites its history

Upstream rewrote history once, between v0.10.23 and v0.11.3, and moved its tags. The only merge base
left was the first commit, so a plain merge conflicted everywhere. The fix keeps `main`
fast-forward: take the tag's tree whole, then restore the fork's files.

```sh
git fetch --tags --force upstream
git merge --no-commit -s ours <tag>
git read-tree -u --reset <tag>
git checkout HEAD -- BRADYCAST.md Scripts/bradycast.sh   # then re-add the AGENTS.md fork note
```

## Build only

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer Scripts/bradycast.sh build
```

Needs Xcode 26+, and the `Developer ID Application: BRADY MATTHEW STROUD` identity in the login
keychain. `xcodegen` is only needed after editing `project.yml`.

## Data

Lives under `~/Library/Application Support/com.bradycast.app/` and
`~/Library/Preferences/com.bradycast.app.plist`. It was copied from `com.tinycast.app` on
2026-09-17. Clipboard history, snippets and notes are plain files, so keep secrets out of snippets.
