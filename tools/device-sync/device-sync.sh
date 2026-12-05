#!/bin/bash
# AGNG2 device-branch sync agent (pilot, Edgar t7u 2026-12-04 7:21 PM ET).
# Each host works on device/<host> in its pilot clones. Every 60 s (launchd on Macs, loop on the box), on
# demand (--now, also fired by the post-commit hook) and when the relay reports a new push, it:
#   1. fetches origin main + device/*, moves the local main ref forward only (fast-forward),
#   2. brings main into device/<host>: fast-forward when possible, else a normal --no-ff merge only when clean;
#      on a conflict it runs `git merge --abort`, writes a note under conflicts/ and stops that repo,
#   3. pushes device/<host> with a normal push (never forced),
#   4. on the promote host only (PROMOTE=1, proposed: Studio), merges each origin/device/* into main in a
#      persistent promote worktree, again fast-forward or clean --no-ff only, and pushes main normally.
# Write-forward: zero deletions, no reset, no rebase, no force-push. AG_NG_GITHUB_TOKEN and other token env vars
# are unset; auth is the existing gh credential helper. Usage: device-sync.sh --once | --now | --loop | --status
set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
unset AG_NG_GITHUB_TOKEN GH_TOKEN GITHUB_TOKEN GH_ENTERPRISE_TOKEN GITHUB_ENTERPRISE_TOKEN
export GIT_TERMINAL_PROMPT=0 LC_ALL=C
DS="${AGNG2_DS_HOME:-$HOME/.agng2-device-sync}"
[ -f "$DS/config.env" ] || { echo "no $DS/config.env (run install.sh)"; exit 1; }
. "$DS/config.env"
: "${HOST_ID:?}" "${BASE:?}" "${REPOS:?}"; PUSH="${PUSH:-1}"; PROMOTE="${PROMOTE:-0}"; RELAY_URL="${RELAY_URL:-}"
DB="device/$HOST_ID"; LOG="$DS/sync.log"; CONF="$DS/conflicts"; mkdir -p "$CONF" "$DS/promote"
ts() { TZ=America/Detroit date '+%Y-%m-%d %H:%M:%S ET'; }
log() { echo "$(ts) [$HOST_ID] $*" >> "$LOG"; }
anc() { git merge-base --is-ancestor "$1" "$2" 2>/dev/null; }
rev() { git rev-parse -q --verify "$1" 2>/dev/null; }
note() { # repo, where, detail -> conflict note + stop flag (a person clears the flag after resolving)
  local f="$CONF/$1-$(date +%Y%m%dT%H%M%S).md"
  printf '# device-sync conflict\n\n- host: %s\n- repo: %s\n- where: %s\n- detail: %s\n- at: %s\n\nThe merge was aborted; nothing was lost. Resolve by hand with a normal merge, then move %s.STOP aside to resume.\n' \
    "$HOST_ID" "$1" "$2" "$3" "$(ts)" "$1" > "$f"
  touch "$CONF/$1.STOP"; log "CONFLICT $1 ($2): note $f; repo stopped"
}

sync_repo() {
  local r="$1" p="$BASE/$1"
  [ -d "$p/.git" ] || { log "$r: missing clone (pending)"; return; }
  [ -f "$CONF/$r.STOP" ] && { log "$r: stopped (conflict note pending)"; return; }
  cd "$p" || return
  git fetch -q --no-tags origin "+refs/heads/main:refs/remotes/origin/main" "+refs/heads/device/*:refs/remotes/origin/device/*" 2>>"$LOG" || { log "$r: fetch failed"; return; }
  local om; om="$(rev refs/remotes/origin/main)"; [ -n "$om" ] || return
  local lm; lm="$(rev refs/heads/main)"
  # on the promote host main is checked out in the promote worktree, so only promote() moves it
  if [ "$PROMOTE" != 1 ] && [ -n "$lm" ] && [ "$lm" != "$om" ] && anc "$lm" "$om"; then git update-ref refs/heads/main "$om" "$lm" && log "$r: main ff -> ${om:0:8}"; fi
  [ "$(git symbolic-ref --short -q HEAD)" = "$DB" ] || { log "$r: not on $DB, left alone"; return; }
  local od; od="$(rev "refs/remotes/origin/$DB")"
  if [ -n "$od" ] && [ "$od" != "$(rev HEAD)" ] && anc HEAD "$od"; then git merge -q --ff-only "$od" && log "$r: $DB ff from origin -> ${od:0:8}"; fi
  if ! git diff --quiet || ! git diff --cached --quiet; then log "$r: tracked edits present, merge skipped this cycle"
  elif [ "$(rev HEAD)" != "$om" ] && ! anc "$om" HEAD; then
    if anc HEAD "$om"; then git merge -q --ff-only "$om" && log "$r: $DB ff to main ${om:0:8}"
    elif git merge -q --no-ff --no-edit -m "device-sync($HOST_ID): merge main into $DB" "$om" >/dev/null 2>&1; then log "$r: $DB merged main (--no-ff) -> $(rev HEAD | cut -c1-8)"
    else git merge --abort 2>/dev/null; note "$r" "main -> $DB" "merge of ${om:0:8} conflicted"; return; fi
  fi
  if [ "$PUSH" = 1 ]; then
    od="$(rev "refs/remotes/origin/$DB")"; local h; h="$(rev HEAD)"
    if [ "$od" != "$h" ]; then
      if [ -z "$od" ] || anc "$od" HEAD; then git push -q origin "HEAD:refs/heads/$DB" 2>>"$LOG" && log "$r: pushed $DB ${h:0:8}"
      else log "$r: origin/$DB not an ancestor of local (diverged); not pushed, never forced"; fi
    fi
  fi
  [ "$PROMOTE" = 1 ] && promote "$r" "$p"
}

promote() { # merge every origin/device/* into main (promote host only)
  local r="$1" p="$2" w="$DS/promote/$1"
  [ -f "$CONF/$r.promote.STOP" ] && { log "$r: promote stopped (conflict note pending)"; return; }
  if [ ! -d "$w" ]; then (cd "$p" && git worktree add -q "$w" main 2>>"$LOG") || { log "$r: promote worktree failed"; return; }; fi
  cd "$w" || return
  local om; om="$(rev refs/remotes/origin/main)"
  if [ "$(rev HEAD)" != "$om" ] && anc HEAD "$om"; then git merge -q --ff-only "$om"; fi
  local b
  for b in $(git for-each-ref --format='%(refname)' 'refs/remotes/origin/device/'); do
    anc "$b" HEAD && continue
    if anc HEAD "$b"; then git merge -q --ff-only "$b" && log "$r: main ff to ${b#refs/remotes/origin/}"
    elif git merge -q --no-ff --no-edit -m "device-sync(promote@$HOST_ID): merge ${b#refs/remotes/origin/} into main" "$b" >/dev/null 2>&1; then log "$r: main merged ${b#refs/remotes/origin/} (--no-ff)"
    else git merge --abort 2>/dev/null; note "$r.promote" "${b#refs/remotes/origin/} -> main" "conflicted"; touch "$CONF/$r.promote.STOP"; break; fi
  done
  local h; h="$(rev HEAD)"
  if [ "$h" != "$om" ] && anc "$om" HEAD; then git push -q origin "HEAD:refs/heads/main" 2>>"$LOG" && log "$r: promoted main ${om:0:8} -> ${h:0:8}" && git update-ref refs/remotes/origin/main "$h"; fi
}

cycle() {
  local lock="$DS/.lock"
  if ! mkdir "$lock" 2>/dev/null; then
    local o; o="$(cat "$lock/pid" 2>/dev/null)"; [ -n "$o" ] && kill -0 "$o" 2>/dev/null && return 0
    echo $$ > "$lock/pid"
  else echo $$ > "$lock/pid"; fi
  for r in $REPOS; do ( sync_repo "$r" ); done
  date +%s > "$DS/last-cycle"; rm -f "$lock/pid"; rmdir "$lock" 2>/dev/null
}

case "${1:---once}" in
  --once|--now) cycle ;;
  --status) cat "$DS/config.env"; tail -n 20 "$LOG" 2>/dev/null; ls "$CONF" ;;
  --loop)
    last=0; seen=""
    while true; do
      now=$(date +%s); fire=0
      if [ -n "$RELAY_URL" ]; then
        body="$(curl -s -m 5 "$RELAY_URL/sync/latest" 2>/dev/null)"
        if [ -n "$body" ] && [ "$body" != "$seen" ]; then seen="$body"; fire=1; fi
      fi
      [ $((now - last)) -ge 60 ] && fire=1
      if [ "$fire" = 1 ]; then cycle; last=$now; fi
      sleep 10
    done ;;
esac
