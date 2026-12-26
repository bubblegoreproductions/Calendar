#!/bin/bash
# Checks the icon at midnight, on a throwaway Mac (it changes the clock).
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

zone() { sudo ln -sf "/var/db/timezone/zoneinfo/$1" /etc/localtime; }
./install.sh --zip build/Dock-Date.zip

# Cross midnight: pick the zone where it is now 23:xx, then jump to 23:59:50.
ahead=$((23 - 10#$(date -u +%H)))
if [ "$ahead" -gt 14 ]; then ahead=$((ahead - 24)); fi
if [ "$ahead" -ge 0 ]; then zone "Etc/GMT-$ahead"; else zone "Etc/GMT+${ahead#-}"; fi
before="$(date +%-d)"; after="$(date -v+1d +%-d)"
wait_for_last "$before" 75 || die "wrong date before midnight"
sudo systemsetup -setusingnetworktime off >/dev/null 2>&1 || true
# This counter ignores clock changes, unlike bash's SECONDS.
uptime_s() { echo $(($(sysctl -n kern.monotonicclock_usecs | awk '{print $1}') / 1000000)); }
real=$(date +%s); start=$(uptime_s)
sudo date "$(date +%m%d)235950" >/dev/null
changed=yes; wait_for_last "$after" 75 || changed=no
# Put the clock back before reporting, so the runner can reach GitHub.
sudo date "$(date -r $((real + $(uptime_s) - start)) +%m%d%H%M%y.%S)" >/dev/null
[ "$changed" = yes ] || die "did not change at midnight"
pass "icon goes from $before to $after at midnight"
