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

The source carries three fork-only changes, kept small so a tag merge rarely conflicts. Their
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
- **Rear View Mirror** — a floating, resizable, mirrored camera window that stays open, fades to
  55% when it is not focused and remembers where it was left. Vision finds faces and upper bodies a
  few times a second: the largest person is you, and anyone else who stays half a second grows the
  window, flashes a red border and boxes them in red. Run the command again, press Escape or click
  its × to close it, and its bell turns the alert off. `Features/RearViewMirror/` and
  `Tests/TinycastTests/RearViewMirror/` are new. It links Vision into the app, which upstream keeps
  in its helpers only. The edits to upstream files are one command in each `CommandID.swift` switch,
  the run case in `LauncherCoordinator.swift`, the consent case in `DeepLinkConsentPolicy.swift`,
  one line in `AppCore.swift` and two strings in `Resources/Bradycast.xcstrings`.

The fork's own README is `.github/README.md`, which GitHub shows before the root `README.md`, so
upstream's README merges untouched. The landing page is `site/index.html`, one static file. Update
both when a fork feature is added or removed.

Bradycast's other choices are not in the committed source. `FORK_EDITS` in
`Scripts/bradycast-rebrand.py` makes them in the `build/src` copy, so a tag merge never conflicts
over them, and the build stops when one of them no longer matches. Put a new choice there when it is
a small change to a value or a list:

- **Bigger camera**: `Theme.Size.cameraStage` is 720×405, not upstream's 560×315.
- **No AI Chat**: `aiEnabled` is always false, so Quick AI, AI Chat, chat history, MCP and plan
  usage never start, and the AI pane is not in the Settings sidebar. The AI code stays in the
  source, unchanged from upstream. Quick Actions are a separate feature and still work.

`com.bradycast.app` lands on `ReleaseChannel.development`, so the app never checks GitHub for
updates. Updating is a deliberate step here. A weekly scheduled agent runs `Scripts/bradycast.sh
update` and opens a GitHub issue with its report (see Update). Upstream merges dozens of PRs a week,
and a stale fork turns into a large, slow review.

## Branches

- `main` — the last reviewed upstream stable tag, plus the fork changes above, this file, the
  scripts and `.gitignore`, and a fork note at the top of `AGENTS.md`.
- `upstream` remote — `abue-ammar/tinycast`. Never build from its `main`.

## Update

```sh
Scripts/bradycast.sh update            # report on the newest stable tag
Scripts/bradycast.sh update v0.20.0    # report on one tag
Scripts/bradycast.sh merge v0.20.0     # report, then merge it
Scripts/bradycast.sh install           # build, sign, replace /Applications/Bradycast.app, relaunch
git push
```

The report lists the tag's PRs, the commits that touch a trust boundary, the fork's files that
upstream also changed, and a trial merge. When the trial merge is clean, it also runs the rebrand
script on the merged tree, so a `FORK_EDITS` entry that no longer matches shows before the merge.
`build/.fork-files` holds the fork's file list from the last report. The trust boundary paths are
`TRUST_PATHS` in `Scripts/bradycast.sh`.

A fix that cannot wait for the next stable tag can come in with `git cherry-pick -x <commit>`.

Skip a tag if its report shows a commit in `Features/Updates`, `Features/Extensions/Service`,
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
