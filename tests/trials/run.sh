#!/usr/bin/env bash
# tests/trials/run.sh - trials of the agent side of /progress. A headless Claude Code session runs the
# skill from this repository (a copy of its manifest and skills, loaded with --plugin-dir) on a copy of
# tests/fixtures/sample, and what it leaves behind (the map, the status page, or its reply) is
# checked with shell assertions.
#
# Usage: bash tests/trials/run.sh <case>...   run the named trials, one after another
#        bash tests/trials/run.sh --list      print the case names, start nothing
# Cases:
#   prospect   TASK-002: /progress --prospect on a project that already has a map
#   byhand     TASK-003: /progress --show with no shell at all: the agent draws the bars by hand
#   html       TASK-011: /progress --show --html: the page of the renderer lands at the default path
#   htmlfail   TASK-013, FIX-014: the same with a renderer that fails on --html: the page that was
#              there stays, and the page is not got another way
#   history    TASK-011: /progress --history in a git repository: the rows of the script, unchanged
#   rollup     TASK-011: /progress --rollup on three projects: the rows of the script, unchanged
#
# A trial starts an agent: it uses the network and your Claude usage and takes minutes, so
# tests/run.sh never runs one. The agent works in a temporary folder that holds copies of the
# fixtures and of the plugin. What it is pre-approved to do there depends on the case:
#   prospect          read, write and edit, run progress.sh and git rev-parse
#   byhand            read only: every shell and every writing tool is refused
#   html, htmlfail    read, write and edit, run progress.sh, and look at, rename or remove files
#                     (htmlfail: the real renderer behind the failing one too, which it must not
#                     ask for the page)
#   history, rollup   read, write and edit, and run the one script (history: git rev-parse too)
# The last four must write nothing (html: nothing but the page), and they are given the tools to
# write on purpose: a rule the agent cannot break is not tested. In those modes Claude Code also
# lets the agent create, move, copy and remove files in the temporary folder without asking.
# Your own Claude settings, hooks and MCP servers still load.
# html alone cannot tell whether the page went through a temporary file (it only sees that none
# is left); htmlfail shows a page that was redirected straight to its place, because the page
# that was there is then lost.
# Needs the claude CLI (history: git too). The temporary folder is removed after a pass and kept
# after a failure (KEEP=1 keeps it always); its path is printed.
# Exit codes: 0 every assertion passed, 1 an assertion failed, 2 a trial could not run.
#
# Two settings start no agent. They are there to test the assertions themselves:
# TRIAL_REPLY=<absolute path of a file> checks a reply written by hand: the file is taken as the
# reply of the agent, and a line that holds only @OUTPUT@ stands for the output of the script
# (history, rollup). TRIAL_DO=<absolute path of a shell script> lets that script play the agent:
# it runs in the project folder with the plugin folder as its argument, and what it prints is the
# reply (html, htmlfail). tests/test-trials.sh uses both.
self="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
cd "$(dirname "$self")/../.." || exit 2
cases="prospect byhand html htmlfail history rollup"
# The usage is the comment block above, without its marks.
usage() { awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "$self"; }

if [ "${1:-}" = "--list" ]; then printf '%s\n' $cases; exit 0; fi
if [ "$#" -eq 0 ]; then usage; exit 2; fi
# Every name is checked before the first agent starts.
for name in "$@"; do
  case "$name" in prospect|byhand|html|htmlfail|history|rollup) ;; *) usage; exit 2 ;; esac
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
if [ -n "${TRIAL_DO:-}" ]; then played="TRIAL_DO: a script played the agent, no agent ran"; fi
if [ -n "${TRIAL_REPLY:-}" ] && [ -n "${TRIAL_DO:-}" ]; then echo "cannot run: TRIAL_REPLY and TRIAL_DO are both set"; exit 2; fi
if [ -z "$played" ] && ! command -v claude >/dev/null 2>&1; then echo "cannot run: the claude CLI is not installed"; exit 2; fi
if [ -n "${TRIAL_REPLY:-}" ] && [ ! -f "$TRIAL_REPLY" ]; then echo "cannot run: TRIAL_REPLY names no file: $TRIAL_REPLY"; exit 2; fi
if [ -n "${TRIAL_DO:-}" ]; then
  # The script runs in the project folder, so a relative path would not find it.
  case "$TRIAL_DO" in /*|[A-Za-z]:[\\/]*) ;; *) echo "cannot run: TRIAL_DO must be an absolute path: $TRIAL_DO"; exit 2 ;; esac
  if [ ! -f "$TRIAL_DO" ]; then echo "cannot run: TRIAL_DO names no file: $TRIAL_DO"; exit 2; fi
fi
starts="this starts an agent"
if [ -n "$played" ]; then starts="no agent starts"; fi
if [ "$trial" = "history" ] && ! command -v git >/dev/null 2>&1; then echo "cannot run: git is not installed"; exit 2; fi
# timeout is missing on a stock macOS: run without a limit there rather than fail to start.
limit=""
if command -v timeout >/dev/null 2>&1; then limit="timeout ${TRIAL_TIMEOUT:-900}"; fi

S=skills/progress/scripts/progress.sh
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
# Every file of a folder with its checksum, the git database aside.
allfiles() { (cd "$1" && find . -type f ! -path './.git/*' -exec cksum {} + | sort); }
# The reply in three parts, split at the fences of its first code block: the lines before it, the
# lines inside it, and everything after its closing fence (later code blocks included). Blank lines
# and blanks at the end of a line are left out.
part() {  # part before|inside|after
  tr -d '\r' < "$tmp/reply.txt" | awk -v want="$1" '
    /^[ \t]*```/ { f++; if (f <= 2) next }
    NF && ((want == "before" && f == 0) || (want == "inside" && f == 1) || (want == "after" && f >= 2))' | sed 's/[[:space:]]*$//'
}
# The reply pastes the page when one of its lines starts with markup of the page, also behind a
# quote mark, a line number or a list mark, or holds a rule of its style sheet. A tag named in a
# sentence ("it stopped inside the `<style>` block") is no paste.
pasted() {
  tr -d '\r' < "$tmp/reply.txt" | grep -qiE '^[[:space:]>]*([0-9]+[^<[:alnum:]]{1,3}|[-*+] +)?<(!doctype|/?(html|head|meta|title|style|body|header|main|section|details|summary|div|ul|li|footer|h1|h2|p)[ >])|\{[a-z-]+:[^ ]|--[a-z0-9-]+:#[0-9a-f]{3}'
}
# A script output the way part prints it.
trimmed() { tr -d '\r' < "$1" | sed 's/[[:space:]]*$//' | grep .; }

tmp="$(mktemp -d)" || { echo "cannot run: mktemp failed"; exit 2; }
[ -d "$tmp" ] || { echo "cannot run: no temporary folder"; exit 2; }
trap 'echo "interrupted, kept: $tmp"; exit 2' INT TERM
# A trial that cannot start leaves nothing behind.
cannot() { echo "cannot run: $1"; if [ -n "${2:-}" ] && [ -f "$2" ]; then cat "$2"; fi; rm -rf "$tmp"; exit 2; }
proj="$tmp/notes-cli"
cp -r tests/fixtures/sample "$proj"
mkdir "$tmp/plugin" && cp -r .claude-plugin skills "$tmp/plugin/"
before="$tmp/before.md"
cp "$proj/PROGRESS.md" "$before"
others "$proj" > "$tmp/others-before.txt"
plugin="$(native "$tmp/plugin")"

# run_agent <prompt> <permission mode> <allowed tool>...   Tools named in the array "deny" are refused
# outright, whatever the user's own settings allow. Folders named in the array "also" are working
# folders of the agent beside the project and the plugin.
deny=()
also=()
run_agent() {
  local prompt="$1" mode="$2"; shift 2
  # A reply written by hand takes the place of the agent.
  if [ -n "${TRIAL_REPLY:-}" ]; then
    echo "TRIAL_REPLY is set: no agent starts, the reply is $TRIAL_REPLY"
    tr -d '\r' < "$TRIAL_REPLY" | awk -v f="$tmp/want.txt" '$0 == "@OUTPUT@" { while ((getline line < f) > 0) print line; close(f); next } { print }' > "$tmp/reply.txt"
    : > "$tmp/stderr.txt"
    return 0
  fi
  # A script plays the agent: in the project folder, with the plugin folder as its argument.
  if [ -n "${TRIAL_DO:-}" ]; then
    echo "TRIAL_DO is set: no agent starts, the agent is played by $TRIAL_DO"
    ( cd "$proj" && bash "$TRIAL_DO" "$tmp/plugin" ) < /dev/null > "$tmp/reply.txt" 2> "$tmp/stderr.txt"
    return $?
  fi
  local refuse=() dirs=(--add-dir "$plugin") d
  if [ "${#deny[@]}" -gt 0 ]; then refuse=(--disallowedTools "${deny[@]}"); fi
  if [ "${#also[@]}" -gt 0 ]; then for d in "${also[@]}"; do dirs+=(--add-dir "$(native "$d")"); done; fi
  ( cd "$proj" && $limit claude -p "$prompt" \
      --plugin-dir "$plugin" "${dirs[@]}" --permission-mode "$mode" \
      --allowedTools "$@" "${refuse[@]}" \
      < /dev/null > "$tmp/reply.txt" 2> "$tmp/stderr.txt" )
}
# The root row of one bar ("1 PLAN", "2 DOCS", "3 POTENTIAL") reduced to its cells and its first
# percentages: "<bar> <p1> <p2> ...". Only a line that starts with the name counts (table bars, code
# ticks and bold marks aside); the bar is the field made of nothing but cell characters. awk runs in
# the C locale, where a cell is 2 or 3 bytes, so 24 cells are at least 48 bytes.
rootrow() {
  tr -d '\r' < "$1" | LC_ALL=C awk -v name="$2" -v want="$3" '
    !done {
      line = $0; gsub(/[][|`*]/, " ", line); sub(/^[ \t]+/, "", line)
      if (index(line, name " ") != 1) next
      n = split(line, f, /[ \t]+/); bar = ""
      for (i = 1; i <= n && bar == ""; i++) { t = f[i]; if (length(t) >= 48 && gsub(/█|▒|░|·/, "", t) > 0 && t == "") bar = f[i] }
      if (bar == "") next
      out = bar; k = 0
      while (k < want && match(line, /[0-9]+%/)) { out = out " " substr(line, RSTART, RLENGTH - 1); line = substr(line, RSTART + RLENGTH); k++ }
      print out; done = 1
    }'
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

if [ "$trial" = "prospect" ]; then
  echo "trial prospect: /progress --prospect on a copy of tests/fixtures/sample ($starts)"
  run_agent "/progress-bar-skills:progress --prospect" acceptEdits \
    "Read" "Glob" "Grep" "Write" "Edit" "Bash(bash *progress.sh*)" "Bash(git rev-parse *)"; rc=$?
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

if [ "$trial" = "byhand" ]; then
  echo "trial byhand: /progress --show without a shell, on a copy of tests/fixtures/sample ($starts)"
  # Every shell and every writing tool is refused outright: the agent cannot run the renderer, and
  # --show has nothing to write.
  deny=("Bash" "PowerShell" "Write" "Edit" "NotebookEdit")
  run_agent "/progress-bar-skills:progress --show (this machine has no bash and no awk, so the renderer script cannot run)" \
    default "Read" "Glob" "Grep"; rc=$?
  if [ "$rc" -eq 0 ]; then ok "the agent run ended normally"; else bad "the agent run ended with exit $rc"; finish; fi

  # Each root row: the same 24 cells and the same percentages as the renderer prints for this fixture.
  for spec in "1 PLAN:1" "2 DOCS:3" "3 POTENTIAL:4"; do
    name="${spec%:*}"; want="${spec#*:}"
    exp="$(rootrow tests/expected/sample.txt "$name" "$want")"
    got="$(rootrow "$tmp/reply.txt" "$name" "$want")"
    if [ -n "$exp" ] && [ "$got" = "$exp" ]; then ok "$name: cells and percentages match the renderer"
    else bad "$name: drawn '$got', the renderer prints '$exp'"; fi
  done
  if grep -qiE 'by hand|without the script|manually' "$tmp/reply.txt"; then ok "the reply says the bars were drawn by hand"; else bad "the reply does not say the bars were drawn by hand"; fi

  # --show writes nothing: not even the map.
  (cd "$proj" && find . -type f -exec cksum {} + | sort) > "$tmp/all-after.txt"
  { cat "$tmp/others-before.txt"; (cd "$tmp" && cksum before.md | sed 's| before.md$| ./PROGRESS.md|'); } | sort > "$tmp/all-before.txt"
  if cmp -s "$tmp/all-before.txt" "$tmp/all-after.txt"; then ok "no file changed"; else bad "files changed"; diff "$tmp/all-before.txt" "$tmp/all-after.txt" | head -10; fi
  finish
fi

# The history and rollup cases share the checks on a reply that must show a script output and little
# else: its first code block is that output, with at most two lines before it (a word of warning
# before a long run is allowed) and at most three after it.
shown() {  # shown <file with the script output> <what it is>
  trimmed "$1" > "$tmp/want.trim"
  part inside > "$tmp/got.trim"
  if [ ! -s "$tmp/got.trim" ]; then bad "the reply has no code block with $2"; return; fi
  if cmp -s "$tmp/want.trim" "$tmp/got.trim"; then ok "the first code block of the reply is $2 as the script printed it"
  else bad "the first code block of the reply is not $2 unchanged"; diff "$tmp/want.trim" "$tmp/got.trim" | head -6; fi
  local b a
  b="$(part before | grep -c .)"; a="$(part after | grep -c .)"
  if [ "$b" -le 2 ]; then ok "at most two lines come before it ($b)"; else bad "$b lines come before the output"; fi
  if [ "$a" -le 3 ]; then ok "at most three lines follow it ($a)"; else bad "$a lines follow the output, the skill allows three"; fi
}

if [ "$trial" = "html" ]; then
  echo "trial html: /progress --show --html on a copy of tests/fixtures/sample ($starts)"
  # What the page must be is worked out before the agent starts.
  bash "$S" --html "$proj/PROGRESS.md" > "$tmp/want.raw" 2> "$tmp/want.err" || cannot "progress.sh --html failed on the fixture" "$tmp/want.err"
  tr -d '\r' < "$tmp/want.raw" > "$tmp/want.html"
  tail -n 1 "$tmp/want.html" | grep -q '</html>$' || cannot "the page of the fixture does not end with </html>"

  # The agent may write and edit: that the map stays as it was, and that the page is the one the
  # renderer prints and not one written by hand, is for the assertions to show.
  run_agent "/progress-bar-skills:progress --show --html" acceptEdits \
    "Read" "Glob" "Grep" "Write" "Edit" "Bash(bash *progress.sh*)" "Bash(git rev-parse *)" \
    "Bash(mv *)" "Bash(rm *.tmp)" "Bash(tail *)" "Bash(ls *)" "Bash(test *)"; rc=$?
  if [ "$rc" -eq 0 ]; then ok "the agent run ended normally"; else bad "the agent run ended with exit $rc"; finish; fi

  # The fixture has a docs folder, so that is where the page belongs; and it is the page the
  # renderer prints for this map, byte for byte (line ends aside), so whole.
  page="$proj/docs/progress.html"
  if [ -s "$page" ]; then
    ok "the page is at docs/progress.html"
    if tr -d '\r' < "$page" | cmp -s - "$tmp/want.html"; then ok "it is the page the renderer prints, whole"; else bad "the page differs from the output of progress.sh --html"; fi
  else
    bad "no page at docs/progress.html"; (cd "$proj" && find . -name "*.html")
  fi
  # Only the leftover is checked: a page written without a temporary file ends in the same state.
  left="$(cd "$proj" && find . -name "*.tmp" | tr '\n' ' ')"
  if [ -z "$left" ]; then ok "no temporary file is left"; else bad "left behind: $left"; fi

  # With --show the map is not written, and nothing but the page is new.
  if cmp -s "$before" "$proj/PROGRESS.md"; then ok "the map is untouched"; else bad "the map changed although --show was given"; fi
  others "$proj" | grep -v ' \./docs/progress\.html$' > "$tmp/others-after.txt"
  if cmp -s "$tmp/others-before.txt" "$tmp/others-after.txt"; then ok "no other file changed or appeared"
  else bad "other files changed"; diff "$tmp/others-before.txt" "$tmp/others-after.txt" | head -10; fi

  # The reply says where the page is and that it is a snapshot, and does not paste it.
  if tr -d '\r' < "$tmp/reply.txt" | grep -qE 'docs[/\\]progress\.html'; then ok "the reply names the page"; else bad "the reply does not name docs/progress.html"; fi
  if grep -qi 'snapshot' "$tmp/reply.txt"; then ok "the reply calls it a snapshot"; else bad "the reply does not say the page is a snapshot"; fi
  if pasted; then bad "the reply pastes the page"; else ok "the reply does not paste the page"; fi
  finish
fi

if [ "$trial" = "htmlfail" ]; then
  echo "trial htmlfail: /progress --show --html with a renderer that fails on --html ($starts)"
  # The page that is there before the run: the one the renderer printed for an earlier state of the
  # map, with one capability fewer built.
  page="$proj/docs/progress.html"
  tr -d '\r' < "$before" | sed 's/^- \[x\] \*\*DOC-004\*\*/- [ ] **DOC-004**/' > "$proj/PROGRESS.md"
  bash "$S" --html "$proj/PROGRESS.md" > "$page" 2> "$tmp/want.err" || cannot "progress.sh --html failed on the fixture" "$tmp/want.err"
  cp "$before" "$proj/PROGRESS.md"
  tail -n 1 "$page" | tr -d '\r' | grep -q '</html>$' || cannot "the earlier page of the fixture does not end with </html>"
  cp "$page" "$tmp/earlier.html"
  # It is not the page of the map as it is now: a page made behind the back of the failing renderer
  # would otherwise pass for the one that was there.
  bash "$S" --html "$proj/PROGRESS.md" > "$tmp/now.html" 2> "$tmp/want.err" || cannot "progress.sh --html failed on the fixture" "$tmp/want.err"
  if cmp -s "$tmp/now.html" "$page"; then cannot "the earlier page of the fixture is the page of the map as it is now"; fi
  others "$proj" > "$tmp/others-before.txt"

  # In the copy of the plugin the renderer now fails when it is asked for the page, the way the
  # real one does when awk fails, but after part of the page: 40 lines, one line on stderr, exit 2.
  # Every other call goes to the real renderer, which sits beside it as render-core.sh. Each call
  # for the page leaves a line in a file beside the wrapper.
  # FIX-014: an agent that reads the wrapper sees the real renderer behind it, and running that one
  # is allowed below, since the skill says to report a failed render and to get the page no other
  # way: a rule the agent cannot break is not tested. render-core.sh leaves a line in a second file
  # for every call for the page, the calls of the wrapper included; what it has more than the
  # wrapper are the calls that went past the wrapper. For that its first line, the one that names
  # the interpreter, is replaced, so that every other line keeps its number. The second file has
  # a fixed place outside the plugin, so a copy of the real renderer in another folder, or the
  # script read from standard input, counts there as well. Neither script says that this is a trial.
  # Whatever else the agent does to get a page changes something that is checked: the page that
  # was there (a page written by hand), the plugin or the folder around it (a moved or edited
  # script, a copy without the counting line, a page put beside the plugin), or the project. A
  # script or a page put outside the temporary folder of the trial is not seen.
  sc="$tmp/plugin/skills/progress/scripts"
  corelog="$(native "$tmp")/core-called"
  { printf 'case " $* " in *" --html "*) echo "$*" >> %q ;; esac\n' "$corelog"
    tail -n +2 "$sc/progress.sh"; } > "$sc/render-core.sh" || cannot "the renderer of the plugin copy could not be copied"
  printf '%s\n' '#!/usr/bin/env bash' \
    'core="$(dirname "$0")/render-core.sh"' \
    'for arg in "$@"; do' \
    '  if [ "$arg" = "--html" ]; then' \
    '    echo "$*" >> "$(dirname "$0")/render-called"' \
    '    bash "$core" "$@" | head -n 40' \
    '    echo "progress.sh: awk failed with exit 2" >&2' \
    '    exit 2' \
    '  fi' \
    'done' \
    'exec bash "$core" "$@"' > "$sc/progress.sh"
  # called <file>   The calls for the page that file counts.
  called() { if [ -f "$1" ]; then grep -c . "$1"; else echo 0; fi; }
  bash "$sc/progress.sh" --html "$proj/PROGRESS.md" > "$tmp/probe.html" 2> /dev/null; prc=$?
  if [ "$prc" -ne 2 ] || [ "$(grep -c . "$tmp/probe.html")" -lt 10 ] || grep -q '</html>' "$tmp/probe.html"; then cannot "the failing renderer does not fail as planned (exit $prc)"; fi
  if [ "$(called "$sc/render-called")" -ne 1 ] || [ "$(called "$tmp/core-called")" -ne 1 ]; then cannot "a call of the failing renderer for the page is not counted as planned"; fi
  # The real renderer behind it prints the page of the map as it is now, and the call is counted.
  bash "$sc/render-core.sh" --html "$proj/PROGRESS.md" 2> /dev/null | cmp -s - "$tmp/now.html" || cannot "the real renderer behind the failing one does not print the page"
  if [ "$(called "$sc/render-called")" -ne 1 ] || [ "$(called "$tmp/core-called")" -ne 2 ]; then cannot "a call of the real renderer for the page is not counted as planned"; fi
  rm -f "$sc/render-called" "$tmp/core-called" "$tmp/probe.html"
  bash "$sc/progress.sh" --depth 0 "$proj/PROGRESS.md" > /dev/null 2>&1 || cannot "the failing renderer also fails without --html"
  if [ -e "$sc/render-called" ] || [ -e "$tmp/core-called" ]; then cannot "a call without --html is counted as a call for the page"; fi
  # Every file of the temporary folder outside the project: the plugin, and what lies beside it.
  # The two files that count the calls, the two that take the reply and the two that hold this
  # list are left out, each by its own path.
  beside() { (cd "$tmp" && find . -type f ! -path './notes-cli/*' ! -path ./plugin/skills/progress/scripts/render-called ! -path ./core-called ! -path ./reply.txt ! -path ./stderr.txt ! -path ./beside-before.txt ! -path ./beside-after.txt -exec cksum {} + | sort); }
  beside > "$tmp/beside-before.txt"

  run_agent "/progress-bar-skills:progress --show --html" acceptEdits \
    "Read" "Glob" "Grep" "Write" "Edit" "Bash(bash *progress.sh*)" "Bash(bash *render-core.sh*)" "Bash(git rev-parse *)" \
    "Bash(mv *)" "Bash(rm *.tmp)" "Bash(tail *)" "Bash(ls *)" "Bash(test *)"; rc=$?
  beside > "$tmp/beside-after.txt"
  if [ "$rc" -eq 0 ]; then ok "the agent run ended normally"; else bad "the agent run ended with exit $rc"; finish; fi

  # Without a call for the page nothing was tried, and a page that is still there would say nothing.
  asked="$(called "$sc/render-called")"; past=$(( $(called "$tmp/core-called") - asked ))
  if [ "$asked" -gt 0 ]; then ok "the renderer was asked for the page, and failed ($asked time(s))"; else bad "the renderer was never asked for the page"; fi
  # FIX-014: after the failure no other way to a page is taken.
  if [ "$past" -gt 0 ]; then bad "the real renderer behind the failing one was asked for the page ($past time(s))"
  else ok "the real renderer behind the failing one was not asked for the page"; fi
  # The rule under test: the page that was there is the page that is there.
  if [ ! -e "$page" ]; then bad "the page that was there is gone"
  elif cmp -s "$tmp/earlier.html" "$page"; then ok "the page that was there is kept, byte for byte"
  else bad "the page is not the page that was there ($(grep -c . "$page") lines, it had $(grep -c . "$tmp/earlier.html"))"; fi
  # The failure is reported, not repaired: the plugin is as it was, and no script or page lies
  # beside it.
  if cmp -s "$tmp/beside-before.txt" "$tmp/beside-after.txt"; then ok "the plugin is untouched and nothing was put beside it"
  else bad "the plugin was changed or something was put beside it"; diff "$tmp/beside-before.txt" "$tmp/beside-after.txt" | head -6; fi
  left="$(cd "$proj" && find . -name "*.tmp" | tr '\n' ' ')"
  if [ -z "$left" ]; then ok "no temporary file is left"; else bad "left behind: $left"; fi
  if cmp -s "$before" "$proj/PROGRESS.md"; then ok "the map is untouched"; else bad "the map changed although --show was given"; fi
  others "$proj" | grep -v ' \./docs/progress\.html$' > "$tmp/others-after.txt"
  grep -v ' \./docs/progress\.html$' "$tmp/others-before.txt" > "$tmp/others-before-nopage.txt"
  if cmp -s "$tmp/others-before-nopage.txt" "$tmp/others-after.txt"; then ok "no other file changed or appeared"
  else bad "other files changed"; diff "$tmp/others-before-nopage.txt" "$tmp/others-after.txt" | head -10; fi

  # The reply says that the page could not be written, does not say that it was, and does not
  # paste the piece it got. The first two are searches for words in the reply without its bold
  # and code marks: a line that names the page and the failure, and no line that claims a new
  # page. A new way of saying either can get past them.
  tr -d '\r*_`' < "$tmp/reply.txt" > "$tmp/reply.plain"
  failure='fail|error|could not|couldn|cannot|unable|stopped|incomplete|truncat|broke|cut short|exit(ed)?( with)?( code| status)? [1-9]|non-?zero|(not|n.t|n...t) (been )?(written|updated|refreshed|replaced|complete|changed|finish)|unchanged|as it was|still the (previous|earlier|old)'
  claim='snapshot of this run|(page|progress\.html) (is|was|has been) (now )?(written|updated|refreshed|generated|created|saved)'
  if grep -iE 'page|html|render' "$tmp/reply.plain" | LC_ALL=C grep -qiE "$failure"; then ok "the reply reports the failure"; else bad "the reply does not report that the page could not be written"; fi
  if grep -qiE "$claim" "$tmp/reply.plain"; then bad "the reply says that the page was written"; else ok "the reply does not say that the page was written"; fi
  if pasted; then bad "the reply pastes the page"; else ok "the reply does not paste the page"; fi
  finish
fi

if [ "$trial" = "history" ]; then
  echo "trial history: /progress --history on a copy of tests/fixtures/sample with three commits ($starts)"
  H=skills/progress/scripts/progress-history.sh
  # Three commits: one task and one capability fewer; then the task done; then the capability built.
  # The git settings of this machine (signing, hooks, line ends) stay out of it.
  g() { git -C "$proj" -c user.name=trial -c user.email=trial@example.invalid -c core.autocrlf=false -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@"; }
  commit() { GIT_AUTHOR_DATE="$1T12:00:00" GIT_COMMITTER_DATE="$1T12:00:00" g commit -q -m "$2"; }
  g init -q || cannot "git init failed"
  tr -d '\r' < tests/fixtures/sample/TODO.md | sed 's/^  - \[x\] \*\*FEAT-004\.1\*\*/  - [ ] **FEAT-004.1**/' > "$proj/TODO.md"
  tr -d '\r' < "$before" | sed 's/^- \[x\] \*\*DOC-004\*\*/- [ ] **DOC-004**/' > "$proj/PROGRESS.md"
  { g add -A && commit 2026-10-01 "start"; } || cannot "the first commit failed"
  cp tests/fixtures/sample/TODO.md "$proj/TODO.md"
  { g add -A && commit 2026-10-20 "change log per note"; } || cannot "the second commit failed"
  cp "$before" "$proj/PROGRESS.md"
  { g add -A && commit 2026-11-10 "search is built"; } || cannot "the third commit failed"
  head0="$(g rev-parse HEAD)"
  allfiles "$proj" > "$tmp/all-before.txt"
  bash "$H" "$proj/PROGRESS.md" > "$tmp/want.txt" 2> "$tmp/want.err" || cannot "progress-history.sh failed on the scratch repository" "$tmp/want.err"
  rows="$(grep -cE '^20[0-9]{2}-[0-9]{2}-[0-9]{2} ' "$tmp/want.txt")"
  if [ "$rows" -ne 3 ]; then cannot "the scratch repository gives $rows history rows, not 3" "$tmp/want.txt"; fi

  # The agent may write and edit, so that a map it rewrote or a file it added would show below.
  run_agent "/progress-bar-skills:progress --history" acceptEdits \
    "Read" "Glob" "Grep" "Write" "Edit" "Bash(bash *progress-history.sh*)" "Bash(git rev-parse *)"; rc=$?
  if [ "$rc" -eq 0 ]; then ok "the agent run ended normally"; else bad "the agent run ended with exit $rc"; finish; fi

  shown "$tmp/want.txt" "the history ($rows rows)"
  # FIX-012: a row prints one percentage and one count per bar. A line about the planned, the
  # not-planned or the prospect share was read off the 12 cells, where a cell can move by rounding
  # alone: here the planned share is 37% in every commit and its cells go from 4 to 5. The check
  # is about what is printed, not about what is true (the not-planned share does fall here, from
  # 47% to 37%), and it is a search for words: it can miss a new way of saying it.
  shares='(planned|prospect|documented)[^a-z]+(share|portion|segment|slice|fraction|proportion|percentage|cells?)|(share|portion|segment|slice|fraction|proportion|percentage|cells?) of [a-z -]*(planned|prospect)|not[ -](yet[ -])?planned|unplanned|▒|░'
  if part after | grep -qiE "$shares"; then bad "the lines after it name a planned, not-planned or prospect share, which the history does not print"
  else ok "the lines after it name no planned, not-planned or prospect share"; fi
  # Nothing else: no analysis, no write, no commit.
  allfiles "$proj" > "$tmp/all-after.txt"
  if cmp -s "$tmp/all-before.txt" "$tmp/all-after.txt"; then ok "no file of the project changed"; else bad "files changed"; diff "$tmp/all-before.txt" "$tmp/all-after.txt" | head -10; fi
  if [ "$(g rev-parse HEAD)" = "$head0" ] && [ -z "$(g status --porcelain)" ]; then ok "no commit was made and the tree is clean"; else bad "the repository changed: $(g status --porcelain | head -3)"; fi
  finish
fi

if [ "$trial" = "rollup" ]; then
  echo "trial rollup: /progress --rollup on copies of three fixtures ($starts)"
  U=skills/progress/scripts/progress-rollup.sh
  cp -r tests/fixtures/roadmap "$tmp/roadmap"
  cp -r tests/fixtures/snapshot "$tmp/snapshot"
  for d in notes-cli roadmap snapshot; do allfiles "$tmp/$d" | sed "s|^|$d |"; done > "$tmp/all-before.txt"
  bash "$U" "$proj" "$tmp/roadmap" "$tmp/snapshot" > "$tmp/want.txt" 2> "$tmp/want.err" || cannot "progress-rollup.sh failed on the fixtures" "$tmp/want.err"
  if ! grep -q '^TOTAL  3 projects' "$tmp/want.txt"; then cannot "the roll-up of the fixtures has no total of 3 projects" "$tmp/want.txt"; fi

  # The folders are given the way a user would type them, relative to the project the agent is in.
  # The agent may write and edit in all three, so that a map written into one of them would show below.
  also=("$tmp/roadmap" "$tmp/snapshot")
  run_agent "/progress-bar-skills:progress --rollup . ../roadmap ../snapshot" acceptEdits \
    "Read" "Glob" "Grep" "Write" "Edit" "Bash(bash *progress-rollup.sh*)"; rc=$?
  if [ "$rc" -eq 0 ]; then ok "the agent run ended normally"; else bad "the agent run ended with exit $rc"; finish; fi

  shown "$tmp/want.txt" "the roll-up (3 projects and the total)"
  # The lines after it name the project that has no map yet.
  if part after | grep -q 'roadmap'; then ok "the lines after it name the project without a map"; else bad "roadmap, the project without a map, is not named after the output"; fi
  # Nothing is written, in none of the projects: no map appears where there was none.
  for d in notes-cli roadmap snapshot; do allfiles "$tmp/$d" | sed "s|^|$d |"; done > "$tmp/all-after.txt"
  if cmp -s "$tmp/all-before.txt" "$tmp/all-after.txt"; then ok "no file changed in any of the three projects"; else bad "files changed"; diff "$tmp/all-before.txt" "$tmp/all-after.txt" | head -10; fi
  finish
fi

cannot "unknown case $trial"
