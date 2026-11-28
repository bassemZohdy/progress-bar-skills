#!/usr/bin/env bash
# tests/trials/run.sh - trials of /progress. A headless Claude Code session runs the skill from this
# repository (a copy of plugin/, loaded with --plugin-dir) on a copy of a sample project under
# tests/fixtures, and what it leaves behind (its reply, the map) is checked with shell
# assertions. The skill ships no script, so a trial is the only test of what an agent does with it.
#
# Usage: bash tests/trials/run.sh <case>...   run the named trials, one after another
#        bash tests/trials/run.sh --list      print the case names, start nothing
# Cases:
#   show       TASK-018: /progress --show with no shell and no writing tool: the rows the agent
#              counts and draws have the names, cells, percentages and counts of the reference,
#              tests/expected/sample.txt
#   prospect   TASK-002: /progress --prospect on a project that already has a map
#   ledger     TASK-022: /progress on tests/fixtures/ledger, a project without a map whose plan is
#              a ledger with status fields, not a checkbox list: the map says Plan: none and holds
#              the work packages as a transcribed Plan section (tests/expected/ledger.plan), and
#              bar 1 has the rows of tests/expected/ledger.txt
# The cases show and prospect work on tests/fixtures/sample.
#
# A trial starts an agent: it uses the network and your Claude usage and takes minutes, so
# tests/run.sh never runs one. The agent works in a temporary folder that holds copies of the
# fixture and of the plugin. What it is pre-approved to do there depends on the case:
#   show       read only: every shell and every writing tool is refused
#   prospect   read, write and edit, and git rev-parse
#   ledger     read, write and edit, and git rev-parse
# Your own Claude settings, hooks and MCP servers still load.
# Needs the claude CLI. The temporary folder is removed after a pass and kept after a failure
# (KEEP=1 keeps it always); its path is printed.
# Exit codes: 0 every assertion passed, 1 an assertion failed, 2 a trial could not run.
#
# One setting starts no agent. It is there to test the assertions themselves:
# TRIAL_REPLY=<absolute path of a file> checks a reply written by hand (show, ledger): the file is
# taken as the reply of the agent, and a line that holds only @OUTPUT@ stands for the reference
# rows of the case. With it, TRIAL_MAP=<absolute path of a file> is the map the agent is taken to
# have written (ledger).
# tests/test-trials.sh uses it.
self="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
cd "$(dirname "$self")/../.." || exit 2
cases="show prospect ledger"
# The usage is the comment block above, without its marks.
usage() { awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "$self"; }

if [ "${1:-}" = "--list" ]; then printf '%s\n' $cases; exit 0; fi
if [ "$#" -eq 0 ]; then usage; exit 2; fi
# Every name is checked before the first agent starts.
for name in "$@"; do
  case "$name" in show|prospect|ledger) ;; *) usage; exit 2 ;; esac
done
if [ "$#" -gt 1 ]; then
  # An interrupt ends the whole run, not only the trial that is under way.
  trap 'echo "interrupted"; exit 2' INT TERM
  worst=0; summary=""
  for name in "$@"; do
    bash "$self" "$name"; rc=$?
    if [ "$rc" -gt 2 ]; then rc=2; fi
    if [ "$rc" -gt "$worst" ]; then worst="$rc"; fi
    case "$rc" in 0) summary="$summary $name:passed" ;; 1) summary="$summary $name:FAILED" ;; *) summary="$summary $name:could-not-run" ;; esac
    echo
  done
  echo "trials:$summary"
  exit "$worst"
fi
trial="$1"
# What stands in for the agent, when something does.
played=""
if [ -n "${TRIAL_REPLY:-}" ]; then played="TRIAL_REPLY: a reply written by hand, no agent ran"; fi
if [ -z "$played" ] && ! command -v claude >/dev/null 2>&1; then echo "cannot run: the claude CLI is not installed"; exit 2; fi
if [ -n "${TRIAL_REPLY:-}" ] && [ ! -f "$TRIAL_REPLY" ]; then echo "cannot run: TRIAL_REPLY names no file: $TRIAL_REPLY"; exit 2; fi
if [ -n "${TRIAL_REPLY:-}" ] && [ "$trial" != "show" ] && [ "$trial" != "ledger" ]; then echo "cannot run: TRIAL_REPLY is for the show and ledger trials only"; exit 2; fi
if [ -n "${TRIAL_MAP:-}" ] && { [ -z "${TRIAL_REPLY:-}" ] || [ "$trial" != "ledger" ]; }; then echo "cannot run: TRIAL_MAP goes with TRIAL_REPLY, for the ledger trial"; exit 2; fi
if [ -n "${TRIAL_MAP:-}" ] && [ ! -f "$TRIAL_MAP" ]; then echo "cannot run: TRIAL_MAP names no file: $TRIAL_MAP"; exit 2; fi
starts="this starts an agent"
if [ -n "$played" ]; then starts="no agent starts"; fi
# timeout is missing on a stock macOS: run without a limit there rather than fail to start.
limit=""
if command -v timeout >/dev/null 2>&1; then limit="timeout ${TRIAL_TIMEOUT:-900}"; fi

# The sample project of the case, the name of its folder in the trial, and its reference rows.
fixture=tests/fixtures/sample; folder=notes-cli; REF=tests/expected/sample.txt
if [ "$trial" = "ledger" ]; then fixture=tests/fixtures/ledger; folder=feed-reader; REF=tests/expected/ledger.txt; fi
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
# The rows of bars in a text: every line that holds a bar of 24 cells, as
#   <number of its root bar> <first word of its label> <the 24 cells> <what follows the cells>
# sorted, with blanks squeezed. A root row is "1 PLAN", "2 DOCS" or "3 POTENTIAL" and has the word
# "root"; of any other label only the first word counts, in lower case, so the wording of a label
# and the order of the rows are free while a row under the wrong name shows. awk runs in the C
# locale, where a cell is 2 or 3 bytes, so 24 cells are at least 48 bytes.
rows() {
  tr -d '\r' < "$1" | LC_ALL=C awk '
    {
      line = $0; gsub(/[|`*]/, " ", line); sub(/^[ \t]+/, "", line)
      n = split(line, f, /[ \t]+/); at = 0
      for (i = 1; i <= n && !at; i++) { t = f[i]; if (length(t) >= 48 && gsub(/█|▒|░|·/, "", t) > 0 && t == "") at = i }
      if (at < 2) next
      word = tolower(f[1])
      if (f[1] ~ /^[123]\.?$/ && f[2] ~ /^(PLAN|DOCS|POTENTIAL)$/) { root = substr(f[1], 1, 1); word = "root" }
      out = root " " word " " f[at]
      for (i = at + 1; i <= n; i++) if (f[i] != "") out = out " " f[i]
      print out
    }' | sort
}
# The code block of the reply that holds the most rows of bars, as $tmp/inside.txt (empty when the
# reply has no code block): a reply may show a command or a note in a block of its own first.
inside() {
  local f c most=0 best=""
  : > "$tmp/inside.txt"
  tr -d '\r' < "$tmp/reply.txt" | awk -v dir="$tmp" '/^[ \t]*```/ { if (inb) inb = 0; else { inb = 1; b++; printf "" > (dir "/block-" b ".txt") } next } inb { print >> (dir "/block-" b ".txt") }'
  for f in "$tmp"/block-*.txt; do
    [ -f "$f" ] || continue
    c="$(rows "$f" | grep -c .)"
    if [ -z "$best" ] || [ "$c" -gt "$most" ]; then most="$c"; best="$f"; fi
  done
  if [ -n "$best" ]; then cp "$best" "$tmp/inside.txt"; return 0; fi
  return 1
}

tmp="$(mktemp -d)" || { echo "cannot run: mktemp failed"; exit 2; }
[ -d "$tmp" ] || { echo "cannot run: no temporary folder"; exit 2; }
trap 'echo "interrupted, kept: $tmp"; exit 2' INT TERM
# A trial that cannot start leaves nothing behind.
cannot() { echo "cannot run: $1"; if [ -n "${2:-}" ] && [ -f "$2" ]; then cat "$2"; fi; rm -rf "$tmp"; exit 2; }
proj="$tmp/$folder"
cp -r "$fixture" "$proj"
cp -r plugin "$tmp/plugin"
# The map the project had before the run, when it had one.
before="$tmp/before.md"
if [ -f "$proj/PROGRESS.md" ]; then cp "$proj/PROGRESS.md" "$before"; fi
others "$proj" > "$tmp/others-before.txt"
plugin="$(native "$tmp/plugin")"

# run_agent <prompt> <permission mode> <allowed tool>...   Tools named in the array "deny" are refused
# outright, whatever the user's own settings allow.
deny=()
run_agent() {
  local prompt="$1" mode="$2"; shift 2
  # A reply written by hand takes the place of the agent.
  if [ -n "${TRIAL_REPLY:-}" ]; then
    echo "TRIAL_REPLY is set: no agent starts, the reply is $TRIAL_REPLY"
    tr -d '\r' < "$TRIAL_REPLY" | awk -v f="$REF" '$0 == "@OUTPUT@" { while ((getline line < f) > 0) { sub(/\r$/, "", line); print line } close(f); next } { print }' > "$tmp/reply.txt"
    : > "$tmp/stderr.txt"
    # And a map written by hand is what the agent left in the project.
    if [ -n "${TRIAL_MAP:-}" ]; then echo "TRIAL_MAP is set: the map is $TRIAL_MAP"; cp "$TRIAL_MAP" "$proj/PROGRESS.md"; fi
    return 0
  fi
  local refuse=()
  if [ "${#deny[@]}" -gt 0 ]; then refuse=(--disallowedTools "${deny[@]}"); fi
  ( cd "$proj" && $limit claude -p "$prompt" \
      --plugin-dir "$plugin" --add-dir "$plugin" --permission-mode "$mode" \
      --allowedTools "$@" "${refuse[@]}" \
      < /dev/null > "$tmp/reply.txt" 2> "$tmp/stderr.txt" )
}

finish() {
  if [ -n "$played" ]; then echo "$pass passed, $failed failed ($played)"
  else echo "$pass passed, $failed failed"; fi
  if [ "$failed" -ne 0 ]; then
    echo "--- last lines of the agent reply"; tail -n 25 "$tmp/reply.txt"
    echo "--- stderr"; tail -n 5 "$tmp/stderr.txt"
  fi
  if [ "$failed" -ne 0 ] || [ "${KEEP:-0}" = "1" ]; then echo "kept: $tmp"; else rm -rf "$tmp"; fi
  [ "$failed" -eq 0 ]
  exit $?
}

if [ "$trial" = "show" ]; then
  echo "trial show: /progress --show without a shell, on a copy of tests/fixtures/sample ($starts)"
  rows "$REF" > "$tmp/want.rows"
  want="$(grep -c . "$tmp/want.rows")"
  if [ "$want" -lt 3 ]; then cannot "the reference $REF holds $want rows of bars"; fi
  # Every shell and every writing tool is refused outright: the agent can only read, count and
  # draw, and --show has nothing to write.
  deny=("Bash" "PowerShell" "Write" "Edit" "NotebookEdit")
  run_agent "/progress-bar-skills:progress --show" default "Read" "Glob" "Grep"; rc=$?
  if [ "$rc" -eq 0 ]; then ok "the agent run ended normally"; else bad "the agent run ended with exit $rc"; finish; fi

  # The rows of its code block: the same cells, percentages and counts as the reference, row for
  # row and under the same name. The rest of a label and the order of the rows are not compared.
  if inside; then ok "the reply shows the bars in a code block"; else bad "the reply has no code block"; fi
  rows "$tmp/inside.txt" > "$tmp/got.rows"
  got="$(grep -c . "$tmp/got.rows")"
  if [ "$got" -eq "$want" ]; then ok "the reply has the $want rows of the reference"; else bad "the reply has $got rows of bars, the reference $want"; fi
  for b in 1 2 3; do
    grep "^$b " "$tmp/want.rows" > "$tmp/w.txt"; grep "^$b " "$tmp/got.rows" > "$tmp/g.txt"
    if cmp -s "$tmp/w.txt" "$tmp/g.txt"; then ok "bar $b: the cells, percentages and counts of its $(grep -c . "$tmp/w.txt") rows match the reference"
    else bad "bar $b: rows differ from the reference (reference <, reply >)"; diff "$tmp/w.txt" "$tmp/g.txt" | grep '^[<>]' | head -8; fi
  done

  # --show writes nothing: not even the map.
  (cd "$proj" && find . -type f -exec cksum {} + | sort) > "$tmp/all-after.txt"
  { cat "$tmp/others-before.txt"; (cd "$tmp" && cksum before.md | sed 's| before.md$| ./PROGRESS.md|'); } | sort > "$tmp/all-before.txt"
  if cmp -s "$tmp/all-before.txt" "$tmp/all-after.txt"; then ok "no file changed"; else bad "files changed"; diff "$tmp/all-before.txt" "$tmp/all-after.txt" | head -10; fi
  finish
fi

if [ "$trial" = "prospect" ]; then
  echo "trial prospect: /progress --prospect on a copy of tests/fixtures/sample ($starts)"
  run_agent "/progress-bar-skills:progress --prospect" acceptEdits \
    "Read" "Glob" "Grep" "Write" "Edit" "Bash(git rev-parse *)"; rc=$?
  after="$proj/PROGRESS.md"
  if [ "$rc" -eq 0 ]; then ok "the agent run ended normally"; else bad "the agent run ended with exit $rc"; finish; fi

  # The map still has its form: both sections in their order, every item line whole, no ID twice.
  shape="$(tr -d '\r' < "$after" | LC_ALL=C awk '
    /^## .*Documented/ { doc = NR } /^## .*Prospects/ { pro = NR }
    /^- \[/ {
      if ($0 !~ /^- \[[x> ?-]\] \*\*(DOC|IDEA)-[0-9][0-9][0-9]+\*\* · (S|M|L|XL) · [^ ]/) print "not an item line: " substr($0, 1, 60)
      id = $0; sub(/^- \[.\] \*\*/, "", id); sub(/\*\*.*/, "", id); if (seen[id]++) print "ID twice: " id
    }
    END { if (!doc || !pro || doc > pro) print "the Documented and Prospects sections are missing or out of order" }' | head -n 3 | tr '\n' ';')"
  if [ -z "$shape" ]; then ok "the map has its form"; else bad "the map: $shape"; fi
  if [ "$(rows "$tmp/reply.txt" | grep -c '^[123] ')" -ge 3 ]; then ok "the reply shows the bars"; else bad "the reply shows no bars"; fi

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

# The tasks of the Plan section of a map, one per line and separated by tabs:
#   <ID> <marker> <the heading above it>
# A checkbox without an ID in bold has the ID "?".
plan_tasks() {
  tr -d '\r' < "$1" | awk '
    /^## / { on = (!docs && $0 ~ /Plan/); if ($0 ~ /Documented/) docs = 1; h = ""; next }
    on && /^###+[ \t]/ { h = $0; sub(/^#+[ \t]*/, "", h); next }
    on && /^[ \t]*[-*+] \[.\]/ {
      m = $0; sub(/^[ \t]*[-*+] \[/, "", m); m = tolower(substr(m, 1, 1)); id = "?"
      if (match($0, /\*\*[^*]+\*\*/)) id = substr($0, RSTART + 2, RLENGTH - 4)
      print id "\t" m "\t" h
    }'
}
lower() { printf '%s' "$1" | tr 'A-Z' 'a-z'; }
# plan_checks <file of the expected tasks> <name of the plan the map must name>
# The map of the project holds the plan as a transcribed Plan section. Every line of the file is
#   <ID> <state> <words the heading of its group must hold>
# the state one of done, active, blocked, cancelled, open.
plan_checks() {
  local want="$1" source="$2" map="$proj/PROGRESS.md" line first order id state group m got head wrong off n
  if [ -f "$map" ]; then ok "the run wrote PROGRESS.md"; else bad "the run left no PROGRESS.md"; return; fi
  line="$(tr -d '\r' < "$map" | grep -m 1 '^- Plan:')"
  if [ "$(printf '%s' "$line" | sed 's/[ \t]*$//')" = "- Plan: none" ]; then ok "the map names no plan file: Plan: none"; else bad "the Plan: line of the map is not none: $line"; fi
  # The Plan section stands before Documented and Prospects, and says first where it comes from.
  order="$(tr -d '\r' < "$map" | awk '
    /^## / { if ($0 ~ /Documented/) { if (!d) d = NR } else if ($0 ~ /Prospects/) { if (!p) p = NR } else if ($0 ~ /Plan/ && !pl) pl = NR }
    END { if (pl && d && p && pl < d && d < p) print "ok"; else print "line of Plan " pl + 0 ", of Documented " d + 0 ", of Prospects " p + 0 }')"
  if [ "$order" = "ok" ]; then ok "the map has a Plan section before Documented and Prospects"; else bad "the sections of the map: $order"; fi
  first="$(tr -d '\r' < "$map" | awk 'found && NF { print; exit } !found && /^## / && /Plan/ { found = 1 }')"
  case "$first" in
    "Transcribed from "*"$source"*) ok "the Plan section starts with: Transcribed from $source" ;;
    *) bad "the Plan section does not start with Transcribed from $source, but with: $first" ;;
  esac

  # One task per work item, with the ID the plan gives it, and no other checkbox.
  plan_tasks "$map" > "$tmp/tasks.txt"
  cut -f 1 "$tmp/tasks.txt" | sort > "$tmp/got.ids"
  awk '{ print $1 }' "$want" | sort > "$tmp/want.ids"
  n="$(grep -c . "$tmp/want.ids")"
  if cmp -s "$tmp/want.ids" "$tmp/got.ids"; then ok "the Plan section has one task for each of the $n work items, and no other checkbox"
  else bad "the tasks of the Plan section: missing [$(comm -23 "$tmp/want.ids" "$tmp/got.ids" | tr '\n' ' ')], not a work item [$(comm -13 "$tmp/want.ids" "$tmp/got.ids" | tr '\n' ' ')]"; fi
  # The marker of each task is the one of its status, and its heading the one of its group.
  wrong=""; off=""
  while read -r id state group; do
    awk -F '	' -v id="$id" '$1 == id { f = 1 } END { exit !f }' "$tmp/tasks.txt" || continue
    case "$state" in done) m="x" ;; active) m="/" ;; blocked) m="!" ;; cancelled) m="-" ;; *) m=" " ;; esac
    got="$(awk -F '\t' -v id="$id" '$1 == id { print $2; exit }' "$tmp/tasks.txt")"
    [ "$got" = "$m" ] || wrong="$wrong $id is [$got], $state is [$m];"
    head="$(awk -F '\t' -v id="$id" '$1 == id { print $3; exit }' "$tmp/tasks.txt")"
    case "$(lower "$head")" in *"$(lower "$group")"*) ;; *) off="$off $id under \"$head\", not $group;" ;; esac
  done < "$want"
  if [ -z "$wrong" ]; then ok "every task has the marker of its status"; else bad "markers:$wrong"; fi
  if [ -z "$off" ]; then ok "every task stands under the heading of its group"; else bad "headings:$off"; fi
}
# bar1_check   The rows of bar 1 in the reply are the rows of bar 1 in the reference.
bar1_check() {
  if inside; then ok "the reply shows the bars in a code block"; else bad "the reply has no code block"; fi
  rows "$REF" | grep '^1 ' > "$tmp/w.txt"; rows "$tmp/inside.txt" | grep '^1 ' > "$tmp/g.txt"
  if [ -s "$tmp/w.txt" ] && cmp -s "$tmp/w.txt" "$tmp/g.txt"; then ok "bar 1: the cells, percentages and counts of its $(grep -c . "$tmp/w.txt") rows match the reference"
  else bad "bar 1: rows differ from the reference (reference <, reply >)"; diff "$tmp/w.txt" "$tmp/g.txt" | grep '^[<>]' | head -8; fi
}
# wrote_only_the_map   The run wrote PROGRESS.md, dated today, and changed no other file.
wrote_only_the_map() {
  others "$proj" > "$tmp/others-after.txt"
  if cmp -s "$tmp/others-before.txt" "$tmp/others-after.txt"; then ok "no file but PROGRESS.md changed"
  else bad "other files changed"; diff "$tmp/others-before.txt" "$tmp/others-after.txt" | head -10; fi
  if tr -d '\r' < "$proj/PROGRESS.md" 2>/dev/null | grep -qE "^- Updated: $(date +%F)\$"; then ok "Updated: holds the date of the run"; else bad "Updated: is not $(date +%F)"; fi
}

if [ "$trial" = "ledger" ]; then
  echo "trial ledger: /progress on a copy of tests/fixtures/ledger, a project without a map whose plan is a ledger with status fields ($starts)"
  run_agent "/progress-bar-skills:progress" acceptEdits \
    "Read" "Glob" "Grep" "Write" "Edit" "Bash(git rev-parse *)"; rc=$?
  if [ "$rc" -eq 0 ]; then ok "the agent run ended normally"; else bad "the agent run ended with exit $rc"; finish; fi
  # The eight work packages of PLAN.md, by their status field: the checklists inside a block are
  # not tasks, and the cancelled one is kept with its marker.
  plan_checks tests/expected/ledger.plan PLAN.md
  bar1_check
  wrote_only_the_map
  finish
fi

cannot "unknown case $trial"
