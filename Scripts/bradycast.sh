#!/bin/sh
# Bradycast: a personal build of Tinycast, signed with Brady's Developer ID.
#
# Name and bundle id go on the xcodebuild line, the same way upstream's release.yml sets them per
# channel. The build runs from a copy in build/src where bradycast-rebrand.py renames the text a
# user reads, so the committed source keeps upstream's name and `git merge <tag>` stays clean.
#
# A bundle id other than com.abueammar.tinycast puts the app on ReleaseChannel.development, which never
# checks GitHub for updates. Updates happen here, on purpose: `bradycast.sh merge <tag>`.
#
#   Scripts/bradycast.sh build            build Release into build/
#   Scripts/bradycast.sh install          build, then replace /Applications/Bradycast.app and relaunch
#   Scripts/bradycast.sh update [tag]     fetch upstream and report on a tag (default: the newest stable)
#   Scripts/bradycast.sh merge <tag>      report, then merge the tag
set -eu

NAME="Bradycast"
BUNDLE_ID="com.bradycast.app"
IDENTITY="Developer ID Application: BRADY MATTHEW STROUD (AQ6HPWB3D9)"
TEAM="AQ6HPWB3D9"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/build/src"
DERIVED="$ROOT/build/DerivedData"
APP="$DERIVED/Build/Products/Release/$NAME.app"
DEST="/Applications/$NAME.app"
TRUST_PATHS="Tinycast/Features/Updates Tinycast/Features/Extensions/Service
  Tinycast/Platform/KeychainSecretStore.swift Tinycast/Platform/ProcessLink.swift
  Tinycast/App/ProcessRole.swift Tinycast/Features/CloudSync Tinycast/Features/Settings/Service
  Tinycast/*.entitlements Config project.yml .github/workflows"

version() { git -C "$ROOT" describe --tags --abbrev=0 --match 'v[0-9]*' | sed 's/^v//'; }
build_number() { git -C "$ROOT" rev-list --count HEAD; }

build() {
  echo "==> Copying source to $SRC"
  rsync -a --delete --exclude /.git --exclude /build/ --exclude /website/ "$ROOT/" "$SRC/"
  python3 "$ROOT/Scripts/bradycast-rebrand.py" "$SRC"
  cd "$SRC"
  echo "==> Building $NAME $(version) ($(build_number))"
  xcodebuild -project Tinycast.xcodeproj -scheme Tinycast -configuration Release \
    -derivedDataPath "$DERIVED" \
    ARCHS=arm64 ONLY_ACTIVE_ARCH=NO \
    CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="$IDENTITY" DEVELOPMENT_TEAM="$TEAM" \
    OTHER_CODE_SIGN_FLAGS="--timestamp" \
    PRODUCT_NAME="$NAME" TINYCAST_BUNDLE_IDENTIFIER="$BUNDLE_ID" \
    DICTATION_EXECUTABLE_NAME="$NAME Dictation" \
    MARKETING_VERSION="$(version)" CURRENT_PROJECT_VERSION="$(build_number)" \
    build -quiet
  echo "==> Verifying signature"
  codesign --verify --deep --strict "$APP"
  codesign -dvv "$APP" 2>&1 | grep -q "^Authority=Developer ID Application" \
    || { echo "not signed with Developer ID"; exit 1; }
  echo "==> $APP"
}

install() {
  build
  echo "==> Installing to $DEST"
  osascript -e "tell application id \"$BUNDLE_ID\" to quit" >/dev/null 2>&1 || true
  sleep 1
  rm -rf "$DEST"
  ditto "$APP" "$DEST"
  open "$DEST"
  echo "==> Running $NAME $(version)"
}

newer_tags() {
  { git tag --list 'v[0-9]*' | grep -v -- '-'; echo "v$(version)"; } | sort -uV \
    | awk -v c="v$(version)" 'seen { print } $0 == c { seen = 1 }'
}

update() {
  cd "$ROOT"
  git fetch -q --tags --force upstream
  current="v$(version)"
  tag="${1:-$(newer_tags | tail -1)}"
  echo "==> On $current. Newer stable tags: $(newer_tags | tr '\n' ' ')"
  [ "$tag" ] || { echo "==> Up to date"; return 0; }
  echo "==> $current..$tag: $(git rev-list --count --no-merges "$current..$tag") commits"
  git log --oneline --no-merges "$current..$tag" | grep -E '\(#[0-9]+\)$' | sed 's/^/    /' || true

  echo "==> Commits that touch a trust boundary (read each before merging):"
  # shellcheck disable=SC2086
  git log --oneline --no-merges "$current..$tag" -- $TRUST_PATHS | sed 's/^/    /'

  echo "==> Fork files upstream also changed:"
  git diff --name-only "$current" HEAD | sort >"$ROOT/build/.fork-files"
  git diff --name-only "$current" "$tag" | sort | comm -12 "$ROOT/build/.fork-files" - | sed 's/^/    /'

  echo "==> Trial merge of $tag:"
  if tree=$(git merge-tree --write-tree --name-only --no-messages HEAD "$tag" 2>/dev/null); then
    echo "    clean"
    trial="$ROOT/build/trial-src"
    rm -rf "$trial" && mkdir -p "$trial"
    git archive "$tree" | tar -x -C "$trial"
    if python3 "$ROOT/Scripts/bradycast-rebrand.py" "$trial" >/dev/null; then
      echo "    rebrand and fork edits still match"
    else
      echo "    the rebrand script fails on $tag: update Scripts/bradycast-rebrand.py"
    fi
    rm -rf "$trial"
  else
    echo "    conflicts in:"
    echo "$tree" | tail -n +2 | sed 's/^/      /'
  fi
}

merge() {
  [ "${1:-}" ] || { echo "usage: $0 merge <tag>"; exit 2; }
  update "$1"
  cd "$ROOT"
  git merge --no-edit "$1"
  echo "==> Merged $1. Review, then: Scripts/bradycast.sh install"
}

case "${1:-build}" in
  build) build ;;
  install) install ;;
  update) update "${2:-}" ;;
  merge) merge "${2:-}" ;;
  *) echo "usage: $0 build|install|update [tag]|merge <tag>"; exit 2 ;;
esac
