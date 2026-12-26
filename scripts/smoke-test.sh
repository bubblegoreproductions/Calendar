#!/bin/bash
# End-to-end test for a throwaway Mac (it changes the time zone).
# Runs in GitHub Actions; do not run it on your own computer.
set -euo pipefail
[ "${CI:-}" = true ] || { echo "Only for CI: this changes system settings." >&2; exit 1; }
cd "$(dirname "$0")/.."

ID=io.github.bubblegoreproductions.dockdate
APP="/Applications/Dock Date.app"
AGENT="$HOME/Library/LaunchAgents/$ID.plist"
OUT=build/evidence; LOG="$OUT/app.log"
mkdir -p "$OUT"
pass() { echo "PASS  $*"; }
die() { echo "FAIL  $*" >&2; cat "$LOG" >&2; exit 1; }
wait_for() { # text, count, seconds
  for _ in $(seq "$3"); do
    [ "$(grep -c "$1" "$LOG" || true)" -ge "$2" ] && return 0
    sleep 1
  done
  return 1
}
wait_for_last() { # day, seconds
  for _ in $(seq "$2"); do
    [ "$(grep -o 'Icon now shows [0-9]*' "$LOG" | tail -1)" = "Icon now shows $1" ] && return 0
    sleep 1
  done
  return 1
}
running() { pgrep -x DockDate | wc -l | tr -d ' '; }
shot() { perl -e 'alarm 15; exec @ARGV' screencapture -x "$OUT/$1.png" || echo "NOTE  no screenshot for $1"; }

/usr/bin/log stream --style compact --predicate "subsystem == '$ID'" > "$LOG" 2>&1 &
STREAM=$!
trap 'kill $STREAM 2>/dev/null || true' EXIT
sleep 3

echo garbage > "$OUT/bad.zip"
if ./install.sh --zip "$OUT/bad.zip"; then die "accepted a damaged zip"; fi
[ ! -e "$APP" ] || die "damaged zip left something behind"
rm "$OUT/bad.zip"
pass "a damaged download is refused"

./install.sh --zip build/Dock-Date.zip
wait_for "Icon now shows $(date +%-d)$" 1 20 || die "wrong date after install"
pass "icon shows today"
sleep 2
! grep -q "Opened calendar" "$LOG" || die "background start opened the calendar"
pass "background start stays quiet"
[ ! -e "$AGENT" ] || die "login item enabled without consent"
pass "login starts disabled"
# Seed a pre-existing opt-in. Reinstall should refresh its executable path.
mkdir -p "$(dirname "$AGENT")"
plutil -create xml1 "$AGENT"
shot 1-today

"$APP/Contents/MacOS/DockDate" --background & sleep 4
[ "$(running)" = 1 ] || die "second copy kept running"
pass "a second copy quits"

# Kiritimati and Pago Pago are 25 hours apart, so their dates always differ.
zone() { sudo ln -sf "/var/db/timezone/zoneinfo/$1" /etc/localtime; }
for place in Pacific/Kiritimati Pacific/Pago_Pago; do
  zone "$place"
  day="$(TZ=$place date +%-d)"
  wait_for_last "$day" 75 || die "did not follow the time zone to $place"
done
pass "icon follows time zone changes"

# `open` on a running app sends the same event as a Dock click.
open "$APP"
wait_for "Opened calendar in browser" 1 30 || die "click did not open the calendar"
pass "click opens the calendar"
sleep 8; shot 3-after-click

defaults write "$ID" useInstalledApp -bool true
open "$APP"
wait_for "Opened calendar in browser" 2 30 || die "no fallback when the calendar app is missing"
pass "falls back to the browser when no calendar app is installed"

./install.sh --zip build/Dock-Date.zip
sleep 4
[ "$(running)" = 1 ] || die "reinstall left $(running) copies"
pass "reinstalling leaves one copy"
plutil -lint "$AGENT" >/dev/null || die "no login item"
[ "$(plutil -extract ProgramArguments.1 raw "$AGENT")" = --background ] || die "not a silent launch"

# Start it the way macOS does at login, with the icon kept in the Dock.
pkill -x DockDate; sleep 2
defaults write com.apple.dock show-recents -bool false
defaults write com.apple.dock persistent-apps -array "<dict><key>tile-data</key><dict><key>file-data</key><dict><key>_CFURLString</key><string>file:///Applications/Dock%20Date.app/</string><key>_CFURLStringType</key><integer>15</integer></dict></dict><key>tile-type</key><string>file-tile</string></dict>"
killall Dock; sleep 5
shot 4-pinned-not-running
starts=$(grep -c "Icon now shows" "$LOG"); opens=$(grep -c "Opened calendar" "$LOG")
launchctl bootstrap "gui/$(id -u)" "$AGENT"
wait_for "Icon now shows" $((starts + 1)) 20 || die "login item did not start the app"
sleep 3
[ "$(grep -c "Opened calendar" "$LOG")" = "$opens" ] || die "login opened the calendar"
pass "login item starts the app quietly"
shot 5-pinned-after-login

./install.sh --uninstall
sleep 2
[ "$(running)" = 0 ] && [ ! -e "$APP" ] && [ ! -e "$AGENT" ] || die "uninstall left something behind"
pass "uninstall removes everything"
