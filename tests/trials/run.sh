#!/usr/bin/env bash
# tests/trials/run.sh - trials of the agent side of /progress. A headless Claude Code session runs the
# skill from this repository (a copy of plugin/, loaded with --plugin-dir) on a copy of
# tests/fixtures/sample, and the map it leaves behind is checked with shell assertions.
#
# Usage: bash tests/trials/run.sh <case>      run one trial
#        bash tests/trials/run.sh --list      print the case names, start nothing
# Cases:
#   prospect   TASK-002: /progress --prospect on a project that already has a map
#
# A trial starts an agent: it uses the network and your Claude usage and takes minutes, so
# tests/run.sh never runs one. The agent works in a temporary folder that holds copies of the
# fixture and of the plugin; it is pre-approved to read, to write and edit there, and to run
# progress.sh and git rev-parse. Your own Claude settings, hooks and MCP servers still load.
# Needs the claude CLI. The temporary folder is removed after a pass and kept after a failure
# (KEEP=1 keeps it always); its path is printed.
# Exit codes: 0 every assertion passed, 1 an assertion failed, 2 the trial could not run.
self="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
cd "$(dirname "$self")/../.." || exit 2
cases="prospect"

case "${1:-}" in
  --list) printf '%s\n' $cases; exit 0 ;;
  prospect) trial="$1" ;;
  *) sed -n '2,17p' "$self" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
if ! command -v claude >/dev/null 2>&1; then echo "cannot run: the claude CLI is not installed"; exit 2; fi
# timeout is missing on a stock macOS: run without a limit there rather than fail to start.
limit=""
if command -v timeout >/dev/null 2>&1; then limit="timeout ${TRIAL_TIMEOUT:-900}"; fi

S=plugin/skills/progress/scripts/progress.sh
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }
# A path the claude executable understands (Windows form under Git Bash).
native() { (cd "$1" && { pwd -W 2>/dev/null || pwd; }); }
# The item lines of a map, its IDs, and each ID with its size.
items() { tr -d '\r' < "$1" | grep -E '^- \[.\] \*\*(DOC|IDEA)-[0-9]+\*\*'; }
ids() { items "$1" | grep -oE '\*\*(DOC|IDEA)-[0-9]+\*\*' | tr -d '*' | sort -u; }
sized() { items "$1" | grep -oE '\*\*(DOC|IDEA)-[0-9]+\*\* · (S|M|L|XL) ·' | sort -u; }
# An item with its detail lines, up to the next item or heading.
block() { tr -d '\r' < "$1" | awk -v id="$2" 'index($0, "**" id "**") && /^- \[/ { on = 1; print; next } on && (/^- \[/ || /^#/) { on = 0 } on { print }'; }
others() { (cd "$1" && find . -type f ! -path './PROGRESS.md' -exec cksum {} + | sort); }

tmp="$(mktemp -d)" || { echo "cannot run: mktemp failed"; exit 2; }
[ -d "$tmp" ] || { echo "cannot run: no temporary folder"; exit 2; }
trap 'echo "interrupted, kept: $tmp"; exit 2' INT TERM
proj="$tmp/notes-cli"
cp -r tests/fixtures/sample "$proj"
cp -r plugin "$tmp/plugin"
before="$tmp/before.md"
cp "$proj/PROGRESS.md" "$before"
others "$proj" > "$tmp/others-before.txt"
plugin="$(native "$tmp/plugin")"

run_agent() {
  ( cd "$proj" && $limit claude -p "$1" \
      --plugin-dir "$plugin" --add-dir "$plugin" --permission-mode acceptEdits \
      --allowedTools "Read" "Glob" "Grep" "Write" "Edit" "Bash(bash *progress.sh*)" "Bash(git rev-parse *)" \
      < /dev/null > "$tmp/reply.txt" 2> "$tmp/stderr.txt" )
}

finish() {
  echo "$pass passed, $failed failed"
  if [ "$failed" -ne 0 ]; then
    echo "--- last lines of the agent reply"; tail -n 25 "$tmp/reply.txt"
    echo "--- stderr"; tail -n 5 "$tmp/stderr.txt"
  fi
  if [ "$failed" -ne 0 ] || [ "${KEEP:-0}" = "1" ]; then echo "kept: $tmp"; else rm -rf "$tmp"; fi
  [ "$failed" -eq 0 ]
  exit $?
}

if [ "$trial" = "prospect" ]; then
  echo "trial prospect: /progress --prospect on a copy of tests/fixtures/sample (this starts an agent)"
  run_agent "/progress-bar-skills:progress --prospect"; rc=$?
  after="$proj/PROGRESS.md"
  if [ "$rc" -eq 0 ]; then ok "the agent run ended normally"; else bad "the agent run ended with exit $rc"; finish; fi

  # The map is still valid, and the reply shows the bars the script drew.
  if bash "$S" --check "$after" > "$tmp/check.txt" 2>&1; then ok "the map passes the check"; else bad "the map fails the check"; cat "$tmp/check.txt"; fi
  if grep -q '3 POTENTIAL' "$tmp/reply.txt"; then ok "the reply shows the bars"; else bad "the reply shows no bars"; fi

  # Nothing the map held is lost: every earlier item is still an item, with the size it had.
  lost="$(comm -23 <(ids "$before") <(ids "$after") | tr '\n' ' ')"
  if [ -z "$lost" ]; then ok "every earlier ID is kept"; else bad "IDs lost: $lost"; fi
  resized="$(comm -23 <(sized "$before") <(sized "$after") | tr '\n' ' ')"
  if [ -z "$resized" ]; then ok "every earlier size is kept"; else bad "items with another size: $resized"; fi

  # Between 1 and 5 new items (none would mean the flag did nothing), all of them open prospects
  # numbered after the highest IDEA the map had.
  top="$(ids "$before" | sed -n 's/^IDEA-//p' | sort -n | tail -n 1)"
  new="$(comm -13 <(ids "$before") <(ids "$after"))"
  n="$(printf '%s' "$new" | grep -c .)"
  if [ "$n" -ge 1 ] && [ "$n" -le 5 ]; then ok "$n new item(s), at most 5"; else bad "$n new items, expected 1 to 5"; fi
  wrong=""
  for id in $new; do
    num="${id#IDEA-}"
    case "$id" in IDEA-*) [ "$((10#$num))" -gt "$((10#${top:-0}))" ] || wrong="$wrong $id(reused number)" ;; *) wrong="$wrong $id(not an IDEA)" ;; esac
    items "$after" | grep -qE "^- \[\?\] \*\*$id\*\*" || wrong="$wrong $id(not an open prospect)"
  done
  if [ -z "$wrong" ]; then ok "the new items are open prospects with fresh IDs"; else bad "new items:$wrong"; fi

  # The dropped prospect stays dropped. Whether it came back under a new ID can only be judged by
  # its words: the fixture dropped a web clipper, a browser extension that posts to the store.
  if items "$after" | grep -qE '^- \[-\] \*\*IDEA-004\*\*'; then ok "IDEA-004 is still dropped"; else bad "IDEA-004 is no longer [-]"; fi
  again=""
  for id in $new; do
    block "$after" "$id" | grep -qiE 'clipper|web clip|browser extension' && again="$again $id"
  done
  if [ -z "$again" ]; then ok "the dropped web clipper is not proposed again"; else bad "proposed again as:$again"; fi

  # The run wrote PROGRESS.md and nothing else, and stamped it with the date of the run.
  others "$proj" > "$tmp/others-after.txt"
  if cmp -s "$tmp/others-before.txt" "$tmp/others-after.txt"; then ok "no file but PROGRESS.md changed"
  else bad "other files changed"; diff "$tmp/others-before.txt" "$tmp/others-after.txt" | head -10; fi
  today="$(date +%F)"
  if tr -d '\r' < "$after" | grep -qE "^- Updated: $today\$"; then ok "Updated: holds the date of the run"; else bad "Updated: is not $today"; fi
  finish
fi
