#!/bin/bash
# Installs, updates or removes Dock Date.
#   install.sh                 install or update to the latest release
#   install.sh --zip FILE      install a copy you already have
#   install.sh --uninstall     remove the app, its login item and its settings
set -euo pipefail

ID="io.github.bubblegoreproductions.dockdate"
RELEASE="https://github.com/bubblegoreproductions/Calendar/releases/latest/download"
NAME="Dock Date.app"
AGENT="$HOME/Library/LaunchAgents/$ID.plist"

fail() { echo "Dock Date: $*" >&2; exit 1; }

stop_app() {
  pkill -x DockDate 2>/dev/null || return 0
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    pgrep -x DockDate >/dev/null || return 0
    sleep 0.5
  done
  fail "the running copy would not quit. Quit it from the Dock and try again."
}

main() {
  [ "$(uname)" = Darwin ] || fail "this app only runs on macOS."

  if [ "${1:-}" = --uninstall ]; then
    stop_app
    rm -f "$AGENT"
    rm -rf "/Applications/$NAME" "$HOME/Applications/$NAME"
    defaults delete "$ID" >/dev/null 2>&1 || true
    echo "Dock Date has been removed."
    return
  fi

  # Not local: the exit trap runs after this function has returned.
  TMP="$(mktemp -d)"
  trap 'rm -rf "$TMP"' EXIT

  if [ "${1:-}" = --zip ]; then
    [ -f "${2:-}" ] || fail "zip file not found: ${2:-none given}"
    cp "$2" "$TMP/Dock-Date.zip"
  elif [ $# -eq 0 ]; then
    echo "Downloading Dock Date..."
    curl -fsSL "$RELEASE/Dock-Date.zip" -o "$TMP/Dock-Date.zip" || fail "download failed. Nothing was changed."
    curl -fsSL "$RELEASE/Dock-Date.zip.sha256" -o "$TMP/Dock-Date.zip.sha256" || fail "download failed. Nothing was changed."
    (cd "$TMP" && shasum -a 256 -c Dock-Date.zip.sha256 >/dev/null) || fail "the download is damaged. Nothing was changed."
  else
    fail "unknown option: $1"
  fi

  ditto -x -k "$TMP/Dock-Date.zip" "$TMP/new" 2>/dev/null || fail "the zip could not be opened. Nothing was changed."
  codesign --verify --strict "$TMP/new/$NAME" 2>/dev/null || fail "the app in the zip is damaged. Nothing was changed."

  local dest=/Applications
  if [ ! -w "$dest" ]; then dest="$HOME/Applications"; mkdir -p "$dest"; fi

  stop_app
  # Keep the old copy until the new one is in place.
  if [ -d "$dest/$NAME" ]; then mv "$dest/$NAME" "$TMP/old.app"; fi
  if ! ditto "$TMP/new/$NAME" "$dest/$NAME"; then
    rm -rf "${dest:?}/$NAME"
    if [ -d "$TMP/old.app" ]; then mv "$TMP/old.app" "$dest/$NAME"; fi
    fail "could not copy the app. Any earlier copy was put back."
  fi

  open -g "$dest/$NAME" --args --background
  echo "Dock Date is installed in $dest and is now in your Dock."
  echo "Drag its icon to where you want it, and it will stay there."
}

main "$@"
