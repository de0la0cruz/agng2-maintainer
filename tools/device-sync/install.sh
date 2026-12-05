#!/bin/bash
# Write-forward installer for the AGNG2 device-branch sync pilot (Edgar t7u 2026-12-04 7:21 PM ET).
# Usage: install.sh <studio|mini|air|box> [--promote] [--no-push] [--base DIR] [--repos "a b c"]
# Creates (only if missing): ~/.agng2-device-sync/{config.env,device-sync.sh}, a pilot clone per repo under BASE
# (default ~/agng2-device, outside ~/Desktop so launchd needs no Full Disk Access), branch device/<host> from the
# clone's current HEAD, the post-commit hook, and the scheduler (launchd agent on macOS, background loop on Linux).
# Never overwrites: an existing different hook or plist is left alone and the new copy is written beside it.
# Refuses to clone below the 5 GiB free-disk floor. Zero deletions, normal pushes only, token env vars unset.
set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
unset AG_NG_GITHUB_TOKEN GH_TOKEN GITHUB_TOKEN GH_ENTERPRISE_TOKEN GITHUB_ENTERPRISE_TOKEN
export GIT_TERMINAL_PROMPT=0
HERE="$(cd "$(dirname "$0")" && pwd)"
HOST_ID="${1:?host id}"; shift
PROMOTE=0; PUSH=1; SCHED=1; BASE="$HOME/agng2-device"; RB="${AGNG2_DS_REMOTE_BASE:-https://github.com/de0la0cruz}"
REPOS="agng2-worker agng2-cloud-bridge agng2-web agng2-cloud-web agng2-maintainer"
while [ $# -gt 0 ]; do case "$1" in
  --promote) PROMOTE=1;; --no-push) PUSH=0;; --no-scheduler) SCHED=0;; --base) BASE="$2"; shift;; --repos) REPOS="$2"; shift;; esac; shift; done
DS="${AGNG2_DS_HOME:-$HOME/.agng2-device-sync}"; mkdir -p "$DS" "$BASE"
say() { echo "[install $HOST_ID] $*"; }
put() { # src dst: write only if absent; if different, write dst.new beside it
  if [ ! -e "$2" ]; then cp "$1" "$2"; say "installed $2"
  elif cmp -s "$1" "$2"; then say "unchanged $2"
  else cp "$1" "$2.new"; say "kept existing $2; new copy at $2.new"; fi; }
FREE_KB="$(df -Pk "$BASE" | awk 'NR==2{print $4}')"
if [ "$FREE_KB" -lt $((5 * 1024 * 1024)) ]; then say "below 5 GiB free floor ($((FREE_KB / 1024)) MiB): nothing installed (pending)"; exit 2; fi
[ -f "$DS/config.env" ] || { printf 'HOST_ID=%s\nBASE=%s\nREPOS="%s"\nPUSH=%s\nPROMOTE=%s\nRELAY_URL=\n' "$HOST_ID" "$BASE" "$REPOS" "$PUSH" "$PROMOTE" > "$DS/config.env"; say "wrote $DS/config.env"; }
put "$HERE/device-sync.sh" "$DS/device-sync.sh"; chmod +x "$DS/device-sync.sh" 2>/dev/null
DB="device/$HOST_ID"
for r in $REPOS; do
  p="$BASE/$r"
  if [ ! -d "$p/.git" ]; then
    if [ -e "$p" ]; then say "$r: $p exists without .git, left alone"; continue; fi
    git clone -q "$RB/$r.git" "$p" || { say "$r: clone failed (pending)"; continue; }
    say "$r: cloned"
  fi
  cd "$p" || continue
  git fetch -q origin "+refs/heads/device/*:refs/remotes/origin/device/*" 2>/dev/null
  if [ "$(git symbolic-ref --short -q HEAD)" != "$DB" ]; then
    if git rev-parse -q --verify "refs/heads/$DB" >/dev/null; then git checkout -q "$DB" && say "$r: on existing $DB"
    elif git rev-parse -q --verify "refs/remotes/origin/$DB" >/dev/null; then git checkout -q -b "$DB" --track "origin/$DB" && say "$r: tracking origin/$DB"
    else git checkout -q -b "$DB" && say "$r: created $DB at $(git rev-parse --short HEAD)"; fi
  fi
  put "$HERE/post-commit" "$p/.git/hooks/post-commit"; chmod +x "$p/.git/hooks/post-commit" 2>/dev/null
  if [ "$PUSH" = 1 ]; then git push -q -u origin "$DB" 2>&1 | tail -1; say "$r: pushed $DB $(git rev-parse --short HEAD)"; fi
done
if [ "$SCHED" = 0 ]; then say "scheduler not installed (--no-scheduler)"
elif [ "$(uname)" = Darwin ]; then
  PL="$HOME/Library/LaunchAgents/com.edgar.agng2.device-sync.plist"; TMP="$DS/com.edgar.agng2.device-sync.plist"
  cat > "$TMP" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.edgar.agng2.device-sync</string>
  <key>ProgramArguments</key><array><string>/bin/bash</string><string>$DS/device-sync.sh</string><string>--loop</string></array>
  <key>RunAtLoad</key><true/><key>KeepAlive</key><true/>
  <key>StandardOutPath</key><string>$DS/launchd.out</string><key>StandardErrorPath</key><string>$DS/launchd.err</string>
</dict></plist>
PL
  put "$TMP" "$PL"
  launchctl list com.edgar.agng2.device-sync >/dev/null 2>&1 || launchctl bootstrap "gui/$(id -u)" "$PL" 2>/dev/null || launchctl load "$PL"
  say "launchd: $(launchctl list | grep agng2.device-sync)"
else
  if [ -f "$DS/loop.pid" ] && kill -0 "$(cat "$DS/loop.pid")" 2>/dev/null; then say "loop already running pid $(cat "$DS/loop.pid")"
  else nohup /bin/bash "$DS/device-sync.sh" --loop >> "$DS/loop.out" 2>&1 & echo $! > "$DS/loop.pid"; say "loop started pid $!"; fi
fi
