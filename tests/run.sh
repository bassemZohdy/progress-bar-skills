#!/usr/bin/env bash
# Tests for skills/progress/scripts/progress.sh. Run from anywhere: bash tests/run.sh
# Each case compares the script's output (and exit code) with a file in tests/expected.
# UPDATE=1 bash tests/run.sh rewrites the expected files: read the diff before committing it.
cd "$(dirname "$0")/.." || exit 2
S=skills/progress/scripts/progress.sh
F=tests/fixtures
pass=0; failed=0

ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }

# case <name> <expected exit code> <args...>
case_() {
  local name="$1" want="$2"; shift 2
  local got rc
  got="$(bash "$S" "$@" 2>&1)"; rc=$?
  if [ "${UPDATE:-0}" = "1" ]; then printf '%s\n' "$got" > "tests/expected/$name.txt"; fi
  if [ "$rc" -ne "$want" ]; then bad "$name: exit $rc, expected $want"; return; fi
  if [ "$got" = "$(cat "tests/expected/$name.txt" 2>/dev/null)" ]; then ok "$name"
  else bad "$name: output differs"; diff <(printf '%s\n' "$got") "tests/expected/$name.txt" | head -20; fi
}

case_ sample 0 "$F/sample/PROGRESS.md"
case_ sample-ascii-depth1 0 --ascii --depth 1 "$F/sample/PROGRESS.md"
case_ sample-depth0-wide 0 --depth 0 --width 40 "$F/sample/PROGRESS.md"
case_ sample-check 0 --check "$F/sample/PROGRESS.md"
case_ bad-check 1 --check "$F/bad/PROGRESS.md"
case_ bad-bars 0 --ascii "$F/bad/PROGRESS.md"
case_ snapshot 0 --ascii "$F/snapshot/PROGRESS.md"
case_ snapshot-check 0 --check "$F/snapshot/PROGRESS.md"
case_ roadmap-no-map 0 --ascii --depth 3 "$F/roadmap/PROGRESS.md"
case_ no-map-check 1 --check "$F/roadmap/PROGRESS.md"
case_ sample-items 0 --ascii --items "$F/sample/PROGRESS.md"
case_ sample-json 0 --json "$F/sample/PROGRESS.md"
case_ usage 2 --bogus

# CRLF input gives the same bars as LF input.
tmp="$(mktemp -d)"
cp -r "$F/sample" "$tmp/sample"
for f in PROGRESS.md TODO.md CHANGELOG.md; do sed 's/$/\r/' "$F/sample/$f" > "$tmp/sample/$f"; done
if [ "$(bash "$S" "$tmp/sample/PROGRESS.md")" = "$(cat tests/expected/sample.txt)" ]; then ok "crlf input"; else bad "crlf input"; fi
# A path with a space works.
mkdir -p "$tmp/my project" && cp -r "$F/sample/." "$tmp/my project/"
if bash "$S" "$tmp/my project/PROGRESS.md" | grep -q '6/10 tasks done'; then ok "path with a space"; else bad "path with a space"; fi
# The script never writes into the project.
before="$(cd "$tmp/sample" && ls -lR | cksum)"
bash "$S" "$tmp/sample/PROGRESS.md" >/dev/null; bash "$S" --check "$tmp/sample/PROGRESS.md" >/dev/null
if [ "$before" = "$(cd "$tmp/sample" && ls -lR | cksum)" ]; then ok "read-only"; else bad "read-only"; fi
rm -rf "$tmp"

# The script holds no carriage return and its version matches the plugin manifest.
if grep -q $'\r' "$S"; then bad "CR byte in $S"; else ok "no CR in script"; fi
v="$(bash "$S" --version | sed 's/^progress.sh //')"
if grep -q "\"version\": \"$v\"" .claude-plugin/plugin.json; then ok "version $v matches the manifest"; else bad "version $v differs from plugin.json"; fi
# Every marker and check code the skill documents exists in the script.
for code in C1 C2 C3 C4 C5 C6 C7 W1 W2 W3 W4; do grep -q "$code" "$S" || bad "check $code missing from script"; done
for code in W1 W3; do grep -q "$code" skills/progress/SKILL.md || bad "SKILL.md no longer mentions $code"; done

# FEAT-004: --items lists the tasks and capabilities under each sub-section.
if bash tests/test-items.sh >/dev/null 2>&1; then ok "--items (tests/test-items.sh)"; else bad "--items: run bash tests/test-items.sh"; fi

# FEAT-005: --json prints the bars as one JSON document.
jout="$(bash tests/test-json.sh 2>&1)"; jrc=$?
if [ "$jrc" -eq 0 ]; then ok "--json (tests/test-json.sh)"; else bad "--json: run bash tests/test-json.sh"; fi
if printf '%s\n' "$jout" | grep -q '^SKIP'; then echo "SKIP --json: the document was not parsed (no jq and no node on this machine)"; fi

# FEAT-008: progress-history.sh shows the bars over time (needs git; its own script skips without it).
hout="$(bash tests/test-history.sh 2>&1)"; hrc=$?
if [ "$hrc" -eq 0 ]; then ok "history (tests/test-history.sh)"; else bad "history: run bash tests/test-history.sh"; fi
if printf '%s\n' "$hout" | grep -q '^SKIP'; then echo "SKIP history: no git on this machine"; fi
v3="$(bash skills/progress/scripts/progress-history.sh --version | sed "s/^progress-history.sh //")"
if [ "$v3" = "$v" ]; then ok "progress-history.sh version $v3 matches"; else bad "progress-history.sh version $v3 differs from $v"; fi

# FEAT-010: --line prints the three bars on one line.
if bash tests/test-line.sh >/dev/null 2>&1; then ok "--line (tests/test-line.sh)"; else bad "--line: run bash tests/test-line.sh"; fi

# FEAT-009: progress-rollup.sh puts several projects side by side.
if bash tests/test-rollup.sh >/dev/null 2>&1; then ok "roll-up (tests/test-rollup.sh)"; else bad "roll-up: run bash tests/test-rollup.sh"; fi
v4="$(bash skills/progress/scripts/progress-rollup.sh --version | sed "s/^progress-rollup.sh //")"
if [ "$v4" = "$v" ]; then ok "progress-rollup.sh version $v4 matches"; else bad "progress-rollup.sh version $v4 differs from $v"; fi

# FEAT-007: --html prints a self-contained status page.
if bash tests/test-html.sh >/dev/null 2>&1; then ok "--html (tests/test-html.sh)"; else bad "--html: run bash tests/test-html.sh"; fi

# FEAT-006: --check --strict fails on a warning.
if bash tests/test-strict.sh >/dev/null 2>&1; then ok "--strict (tests/test-strict.sh)"; else bad "--strict: run bash tests/test-strict.sh"; fi

# FEAT-001: a GitHub issue list becomes the Plan section of a map (its own script, counted as one case here).
if bash tests/test-issues.sh >/dev/null 2>&1; then ok "issues-to-plan (tests/test-issues.sh)"; else bad "issues-to-plan: run bash tests/test-issues.sh"; fi
v2="$(bash skills/progress/scripts/issues-to-plan.sh --version | sed "s/^issues-to-plan.sh //")"
if [ "$v2" = "$v" ]; then ok "issues-to-plan.sh version $v2 matches"; else bad "issues-to-plan.sh version $v2 differs from $v"; fi
if tr -d "\r" < skills/progress/scripts/issues-to-plan.sh | cmp -s - skills/progress/scripts/issues-to-plan.sh; then ok "no CR in issues-to-plan.sh"; else bad "CR byte in issues-to-plan.sh"; fi

# TASK-002, TASK-011: the trial harness parses, lists its cases and refuses a name it does not know;
# the trials themselves start an agent and are not run here.
bash tests/trials/run.sh no-such-case >/dev/null 2>&1; trc=$?
bash tests/trials/run.sh "html history" >/dev/null 2>&1; trc2=$?
if bash -n tests/trials/run.sh && [ "$(bash tests/trials/run.sh --list | tr '\n' ' ')" = "prospect byhand html htmlfail history rollup " ] && [ "$trc" -eq 2 ] && [ "$trc2" -eq 2 ]; then ok "trial harness lists its cases and refuses an unknown name"; else bad "trial harness: --list, or an unknown name is not refused (exit $trc, $trc2)"; fi
# Its usage is its whole header comment, down to the last line.
if [ "$(bash tests/trials/run.sh | tr -d '\r' | tail -n 1)" = "reply (html, htmlfail). tests/test-trials.sh uses both." ]; then ok "trial harness prints its whole usage"; else bad "trial harness: the usage is cut short"; fi

# FIX-012, TASK-013: the assertions of the history and htmlfail trials hold without an agent: on
# replies written by hand and with a script that plays the agent (the history part needs git).
tout="$(bash tests/test-trials.sh 2>&1)"; trc3=$?
if [ "$trc3" -eq 0 ]; then ok "trial assertions (tests/test-trials.sh)"; else bad "trial assertions: run bash tests/test-trials.sh"; fi
if printf '%s\n' "$tout" | grep -q '^SKIP'; then echo "SKIP trial assertions of the history trial: no git on this machine"; fi

# TASK-015: the plugin is the repository itself, the layout the installers of the other agents read:
# the skill at skills/progress, the Claude manifest at .claude-plugin/plugin.json, and the
# marketplace entry with the source "./". No file of the project still names the plugin/ folder it
# came from; the changelog and the backlog, which are history, and this test are not looked at.
# A trial builds its own copy of the plugin at $tmp/plugin: those two ways of writing it are taken
# out of a line before it is searched, so that an old path beside one of them still shows.
old="$(grep -rn 'plugin' README.md PROGRESS.md LICENSE .claude-plugin skills tests 2>/dev/null | grep -v '^tests/run\.sh:' \
  | sed 's#\$tmp/plugin/##g; s#! -path \./plugin/##g' | grep -E '(^|[^-[:alnum:]])plugin/|cp -r plugin|validate plugin|cd plugin|"\./plugin"' \
  | cut -d: -f1 | sort -u | tr '\n' ' ')"
if [ -f skills/progress/SKILL.md ] && [ -f .claude-plugin/plugin.json ] && [ ! -e plugin ] && grep -q '"source": "\./"' .claude-plugin/marketplace.json && [ -z "$old" ]; then ok "the plugin is at the root of the repository"
else bad "the plugin is not at the root of the repository, or a file still names plugin/: $old"; fi

# FEAT-016: the manifests for Claude Code, for the Agent Plugins format and for Gemini CLI agree,
# the skill keeps to the Agent Skills specification, and the README has an install line per agent.
pout="$(bash tests/test-package.sh 2>&1)"; prc=$?
if [ "$prc" -eq 0 ]; then ok "packages (tests/test-package.sh)"; else bad "packages: run bash tests/test-package.sh"; fi
if printf '%s\n' "$pout" | grep -q '^SKIP'; then echo "SKIP packages: the Gemini extension was not validated (no gemini CLI)"; fi

# The plugin and marketplace manifests validate, when the Claude Code CLI is installed.
if command -v claude >/dev/null 2>&1; then
  if claude plugin validate .claude-plugin/plugin.json >/dev/null 2>&1 && claude plugin validate .claude-plugin/marketplace.json >/dev/null 2>&1; then ok "plugin manifests validate"; else bad "claude plugin validate"; fi
else
  echo "SKIP plugin manifests validate (no claude CLI)"
fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
