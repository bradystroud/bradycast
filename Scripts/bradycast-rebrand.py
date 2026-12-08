#!/usr/bin/env python3
"""Rename Tinycast to Bradycast in the text a user reads, inside a build copy of the source.

The committed source stays upstream's, so a tag merge never conflicts over the name. Run by
`bradycast.sh build` against build/src; never point it at the repo itself.

Kept as Tinycast on purpose: the copyright, the tinycast:// URL scheme's name, code identifiers
such as TinycastApp (the whole-word match never touches them), and Support, whose checkout pays
Tinycast's author. FORK_EDITS then say in About and Support that this is a fork of Tinycast, and
make Bradycast's own choices: a bigger camera, and no AI Chat.
"""
import json
import pathlib
import re
import sys

WORD = re.compile(r"\bTinycast\b")
KEEP_LINES = ("Join the Tinycast community",)
PLIST_TEXT = re.compile(r"(<string>)Tinycast(\s)")
ABOUT_LINK = """        AboutLink(
            id: "bradycast", glyph: .brand("BrandGitHub"), title: "Bradycast",
            detail: "github.com/bradystroud/bradycast",
            url: URL(string: "https://github.com/bradystroud/bradycast")!),
"""
# Applied after the rename, so a Tinycast in the new text stays; each old text must match once.
FORK_EDITS = {
    "Windows/About/AboutView.swift": (
        ('Text("A native macOS launcher built for productivity. Fast, lightweight, and open source.")',
         'Text("Brady Stroud\'s personal fork of Tinycast, a lightweight, native macOS launcher.")'),
        ('Text("If it earns a place on your Mac, consider supporting its development.")',
         'Text("Tinycast is free and open source. Support goes to its author, Abue Ammar.")'),
        ('Text("© 2026 Abue Ammar · Released under AGPL-3.0")',
         'Text("Tinycast © 2026 Abue Ammar · Bradycast fork by Brady Stroud · AGPL-3.0")'),
        ("    static let all: [AboutLink] = [\n", "    static let all: [AboutLink] = [\n" + ABOUT_LINK),
        ('title: String(localized: "Website"),', 'title: "Tinycast Website",'),
        ('title: "GitHub",', 'title: "Tinycast on GitHub",'),
        ('detail: "@abue_ammar"', 'detail: "@abue_ammar, Tinycast\'s author"'),
    ),
    "Features/Support/UI/SupportWindowView.swift": (
        ('Text("Enjoying \\(Bundle.main.appDisplayName)?")', 'Text("Support Tinycast")'),
        ('Text("If it earns a place on your Mac, consider supporting its development.")',
         'Text("Bradycast is a fork of Tinycast. This supports its author, Abue Ammar.")'),
    ),
    "Features/Support/UI/SupportCoordinator.swift": (
        ('"Support Bradycast"', '"Support Tinycast"'),
    ),
    "Features/Launcher/Model/CommandID.swift": (
        ('return "Support Bradycast"', 'return "Support Tinycast"'),
    ),
    "Palette/RootPaletteView.swift": (
        ('title: String(localized: "Support Bradycast")',
         'title: String(localized: "Support Tinycast")'),
    ),
    "App/MenuBarItem.swift": (
        ('Button("Support \\(appName)…")', 'Button("Support Tinycast…")'),
    ),
    # Bradycast's own choices, made here so the committed source never conflicts with upstream.
    "DesignSystem/Theme.swift": (
        ("static let cameraStage = CGSize(width: 560, height: 315)",
         "static let cameraStage = CGSize(width: 720, height: 405)"),
    ),
    "Features/Settings/AppSettings.swift": (
        ("didSet { defaults.set(aiEnabled, forKey: Key.aiEnabled.rawValue) }",
         "didSet { if aiEnabled { aiEnabled = false } }"),
        ("        aiEnabled = defaults.bool(forKey: Key.aiEnabled.rawValue)",
         "        aiEnabled = false"),
    ),
    "Features/Settings/SettingsTab.swift": (
        (".calendar, .emoji, .dictation, .ai, .quickActions, .extensions",
         ".calendar, .emoji, .dictation, .quickActions, .extensions"),
    ),
}
RUNTIME_PHRASES = (
    ("in Tinycast extensions", "in Bradycast extensions"),
    ("outside Tinycast.", "outside Bradycast."),
)


def rewrite(path: pathlib.Path, transform) -> int:
    text = path.read_text()
    new, count = transform(text)
    if count:
        path.write_text(new)
    return count


def swift(text: str):
    total = 0
    lines = []
    for line in text.splitlines(keepends=True):
        if not any(keep in line for keep in KEEP_LINES):
            line, count = WORD.subn("Bradycast", line)
            total += count
        lines.append(line)
    return "".join(lines), total


def catalog(text: str):
    """Rename keys and translations alike, so the renamed Swift keys still find theirs."""
    data = json.loads(text)
    total = 0

    def rename(value):
        nonlocal total
        if isinstance(value, dict):
            return {k: rename(v) for k, v in value.items()}
        if isinstance(value, str):
            value, count = WORD.subn("Bradycast", value)
            total += count
        return value

    strings = {}
    for key, entry in data["strings"].items():
        if any(keep in key for keep in KEEP_LINES):
            strings[key] = entry
            continue
        new_key = WORD.sub("Bradycast", key)
        strings[new_key] = rename(entry)
        total += new_key != key
    data["strings"] = strings
    return json.dumps(data, ensure_ascii=False, indent=2) + "\n", total


def runtime(text: str):
    total = 0
    for old, new in RUNTIME_PHRASES:
        total += text.count(old)
        text = text.replace(old, new)
    return text, total


def fork_edits(source: pathlib.Path) -> int:
    for name, edits in FORK_EDITS.items():
        path = source / name
        text = path.read_text()
        for old, new in edits:
            if text.count(old) != 1:
                sys.exit(f"fork edit matched {text.count(old)} times in {name}: {old}")
            text = text.replace(old, new)
        path.write_text(text)
    return sum(len(edits) for edits in FORK_EDITS.values())


def main() -> None:
    root = pathlib.Path(sys.argv[1]).resolve()
    if (root / ".git").exists():
        sys.exit("refusing to rebrand a git checkout; pass the build copy")
    source = root / "Tinycast"
    counts = {
        "swift": sum(rewrite(p, swift) for p in source.rglob("*.swift")),
        "plist": rewrite(source / "Info.plist", lambda t: PLIST_TEXT.subn(r"\1Bradycast\2", t)),
        "catalog": sum(rewrite(p, catalog) for p in (source / "Resources").glob("*.xcstrings")),
        "runtime": rewrite(source / "Resources/RaycastRuntime.generated.js", runtime),
    }
    counts["fork"] = fork_edits(source)
    print("==> Renamed Tinycast to Bradycast: " + ", ".join(f"{n} {k}" for k, n in counts.items()))
    if not all(counts.values()):
        sys.exit("a rename matched nothing; upstream moved the text, so update this script")


main()
