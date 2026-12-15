<h1 align="center">Bradycast</h1>

<p align="center">
  <strong>Tinycast, with eyes in the back of its head.</strong><br>
  A personal fork of <a href="https://github.com/abue-ammar/tinycast">Tinycast</a>, the native macOS launcher by Abue Ammar.
</p>

<p align="center">
  <a href="#why-its-cooler"><strong>Why it's cooler</strong></a> ·
  <a href="#side-by-side"><strong>Side by side</strong></a> ·
  <a href="#build-it"><strong>Build it</strong></a> ·
  <a href="#credit-where-its-due"><strong>Credit</strong></a>
</p>

---

Tinycast is already a great launcher: fuzzy app search, hotkeys, clipboard history, a calculator,
notes, snippets, window management, an emoji picker, and it runs Raycast extensions natively.
Bradycast keeps every bit of that and adds the things Brady wanted that Tinycast doesn't have.

## Why it's cooler

### 🚗 Rear View Mirror

Run **Rear View Mirror** and you get a small, floating, mirrored camera window that stays open
while you work. Move it anywhere, resize it, and it fades back to 55% when you click away.

Then it watches. On-device Vision finds faces and upper bodies a few times a second. The biggest
person in the frame is you. **If anyone else stays behind you for half a second, the window grows,
the border flashes red, and they get a red box around them.** When they've been gone for three
seconds, it shrinks back to where it was. Click the bell to turn the alert off when you expect company.

Nothing leaves your Mac. The camera stops the moment the window closes.

### 🔊 Speak Text

Paste text, press ↵, and your Mac reads it aloud in your Spoken Content voice, with the current
line shown as it goes. Pause, resume or stop from the launcher.

### 😀 AI emoji search, on-device

Search for "nailed it" or "running late" and get the emoji that fit the feeling, not just the ones
whose names match. It runs on Apple's on-device model, so there's no API key and no network call.

### ⎋ Escape goes back, not away

Open a screen with its own hotkey, press Escape, and you land in the root search instead of losing
the launcher. The launcher hotkey shows or hides whatever screen is up.

### 📷 A bigger camera

Open Camera starts at 720×405 instead of 560×315.

### 🤫 No chatbot in your launcher

Tinycast ships Quick AI and an AI Chat window. Bradycast locks them off. Your launcher launches things.

### ✅ Reviewed updates

Tinycast ships fast. Bradycast is built only from upstream's **stable tags**. Before a tag is
merged, `Scripts/bradycast.sh update` reports on every commit that touches a trust boundary
(updates, extensions, the Keychain, entitlements, sync, process links), and does a trial merge. A
weekly cloud agent opens an issue when a new tag is out.

## Side by side

|                                               | Tinycast | Bradycast |
| --------------------------------------------- | :------: | :-------: |
| Launcher, hotkeys, clipboard, notes, snippets |    ✅    |    ✅     |
| Raycast extensions, natively                  |    ✅    |    ✅     |
| Window management, emoji picker, calculator   |    ✅    |    ✅     |
| Rear View Mirror with intruder alert          |          |    ✅     |
| Speak Text                                    |          |    ✅     |
| On-device AI emoji search                     |          |    ✅     |
| Escape goes back to root search               |          |    ✅     |
| Bigger camera                                 |          |    ✅     |
| Quick AI and AI Chat                          |    ✅    | off, on purpose |
| Updates                                       | in-app updater | reviewed stable tags, merged by hand |

## Build it

Bradycast is a personal build, so there's no download. To build your own:

1. Clone this repo on a Mac with macOS 26 or later and Xcode.
2. Install [XcodeGen](https://github.com/yonaskolb/XcodeGen).
3. Set `IDENTITY` and `TEAM` in `Scripts/bradycast.sh` to your own Developer ID.
4. Run `Scripts/bradycast.sh install`.

[BRADYCAST.md](../BRADYCAST.md) explains how the fork is built, what it changes and how it stays
up to date with Tinycast.

## Credit where it's due

Bradycast is Tinycast underneath. Almost all of the code is Abue Ammar's, and About in the app
says so. If you like it, [support Tinycast](https://tinycast.dev/support), and consider just using
[Tinycast](https://tinycast.dev) itself.

Licensed under the [GNU AGPL v3](../LICENSE), like Tinycast. See [NOTICE.md](../NOTICE.md).
