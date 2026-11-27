#!/usr/bin/env bash
# Tests of the repository. Run from anywhere: bash tests/run.sh
# The skill ships no script, so there is no program to test here: what an agent does with the skill
# is tested by the trials (tests/trials/run.sh), which start an agent and are not run by this file.
# This file checks what can be checked without one: the layout, the manifests, and that the
# comparison the trials make is a real one.
cd "$(dirname "$0")/.." || exit 2
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }

# TASK-018: the skill is one Markdown file and nothing that runs comes with it. No file under
# skills/ is anything but Markdown, and none starts with #!.
odd="$(find skills -type f ! -name '*.md' | tr '\n' ' ')"
if [ -f skills/progress/SKILL.md ] && [ -z "$odd" ]; then ok "skills/ holds Markdown only"; else bad "skills/ holds other files: $odd"; fi
run=""; while IFS= read -r f; do
  if [ "$(head -c 2 "$f" | tr -d '\0')" = "#!" ]; then run="$run [$f]"; fi
done <<EOF
$(find skills -type f)
EOF
if [ -z "$run" ]; then ok "no file under skills/ starts with #!"; else bad "files that start with #!:$run"; fi
# The skill, the README and the manifests name no script file, and no argument but the ones the
# skill has. An argument is anything written --like-this, in any case; each file has its list of
# the ones it may hold (the skill: its three, git rev-parse --show-toplevel and the --ref of a
# planning command; the README: the three, and the --marketplace, --dry-run and --list of the
# commands it quotes). A script hidden in a Markdown file without a first line #! is not seen here.
flags() { tr -d '\r' < "$1" | grep -oiE '(^|[^-[:alnum:]])--[a-z][a-z-]*' | sed 's/^[^-]*//' | tr 'A-Z' 'a-z' | sort -u; }
# strange <file> <allowed flag>...   The flags of the file that are not among the allowed ones.
strange() { local f="$1" t out=""; shift; for t in $(flags "$f"); do case " $* " in *" $t "*) ;; *) out="$out $t" ;; esac; done; echo "$out"; }
scripts='scripts/|\.sh([^a-z]|$)|CLAUDE_SKILL_DIR|CLAUDE_PLUGIN_ROOT'
x="$(strange skills/progress/SKILL.md --show --prospect --depth --show-toplevel --ref)"
hits="$(tr -d '\r' < skills/progress/SKILL.md | grep -niE -- "$scripts" | cut -c1-80 | head -n 3 | tr '\n' ';')"
if [ -z "$x" ] && [ -z "$hits" ]; then ok "the skill names no script and no argument but its own"; else bad "the skill names:$x $hits"; fi
x="$(strange README.md --show --prospect --depth --marketplace --dry-run --list)"
hits="$(tr -d '\r' < README.md | grep -niE -- 'skills/progress/scripts|progress\.sh|progress-history|progress-rollup|issues-to-plan|CLAUDE_SKILL_DIR' | cut -c1-80 | head -n 3 | tr '\n' ';')"
if [ -z "$x" ] && [ -z "$hits" ]; then ok "the README names no script of the skill and no argument but the skill's"; else bad "the README names:$x $hits"; fi
x=""; for f in .claude-plugin/plugin.json .claude-plugin/marketplace.json plugin.json gemini-extension.json; do
  if [ -n "$(strange "$f")" ] || tr -d '\r' < "$f" | grep -qiE -- "$scripts|(^|[^a-z])scripts?([^a-z]|\$)"; then x="$x $f"; fi
done
if [ -z "$x" ]; then ok "the manifests name no script and no argument"; else bad "manifests that name a script or an argument:$x"; fi
# The reference rows of the sample project are there for the trials, with all three bars.
if [ "$(grep -cE '^[123] (PLAN|DOCS|POTENTIAL) ' tests/expected/sample.txt)" -eq 3 ]; then ok "tests/expected/sample.txt holds the three bars of the sample project"; else bad "tests/expected/sample.txt does not hold the three bars"; fi

# TASK-015: the plugin is the repository itself, the layout the installers of the other agents read:
# the skill at skills/progress, the Claude manifest at .claude-plugin/plugin.json, and the
# marketplace entry with the source "./". No file of the project still names the plugin/ folder it
# came from; the changelog and the backlog, which are history, and this test are not looked at.
# A trial builds its own copy of the plugin at $tmp/plugin: that way of writing it is taken out of
# a line before it is searched, so that an old path beside it still shows.
old="$(grep -rn 'plugin' README.md PROGRESS.md LICENSE .claude-plugin skills tests 2>/dev/null | grep -v '^tests/run\.sh:' \
  | sed 's#\$tmp/plugin/##g' | grep -E '(^|[^-[:alnum:]])plugin/|cp -r plugin|validate plugin|cd plugin|"\./plugin"' \
  | cut -d: -f1 | sort -u | tr '\n' ' ')"
if [ -f skills/progress/SKILL.md ] && [ -f .claude-plugin/plugin.json ] && [ ! -e plugin ] && grep -q '"source": "\./"' .claude-plugin/marketplace.json && [ -z "$old" ]; then ok "the plugin is at the root of the repository"
else bad "the plugin is not at the root of the repository, or a file still names plugin/: $old"; fi

# FEAT-016: the manifests for Claude Code, for the Agent Plugins format and for Gemini CLI agree,
# the skill keeps to the Agent Skills specification, and the README has an install line per agent.
pout="$(bash tests/test-package.sh 2>&1)"; prc=$?
if [ "$prc" -eq 0 ]; then ok "packages (tests/test-package.sh)"; else bad "packages: run bash tests/test-package.sh"; fi
if printf '%s\n' "$pout" | grep -q '^SKIP'; then echo "SKIP packages: $(printf '%s\n' "$pout" | grep -c '^SKIP') check(s) were not made (no gemini CLI, or no jq and no node)"; fi

# The trial harness parses, lists its cases and refuses a name it does not know; the trials
# themselves start an agent and are not run here.
bash tests/trials/run.sh no-such-case >/dev/null 2>&1; trc=$?
bash tests/trials/run.sh "show prospect" >/dev/null 2>&1; trc2=$?
if bash -n tests/trials/run.sh && [ "$(bash tests/trials/run.sh --list | tr '\n' ' ')" = "show prospect " ] && [ "$trc" -eq 2 ] && [ "$trc2" -eq 2 ]; then ok "trial harness lists its cases and refuses an unknown name"; else bad "trial harness: --list, or an unknown name is not refused (exit $trc, $trc2)"; fi
# Its usage is its whole header comment, down to the last line.
if [ "$(bash tests/trials/run.sh | tr -d '\r' | tail -n 1)" = "tests/test-trials.sh uses it." ]; then ok "trial harness prints its whole usage"; else bad "trial harness: the usage is cut short"; fi

# TASK-018: the comparison of the show trial holds without an agent, on replies written by hand.
tout="$(bash tests/test-trials.sh 2>&1)"; trc3=$?
if [ "$trc3" -eq 0 ]; then ok "trial assertions (tests/test-trials.sh)"; else bad "trial assertions: run bash tests/test-trials.sh"; fi

# The plugin and marketplace manifests validate, when the Claude Code CLI is installed.
if command -v claude >/dev/null 2>&1; then
  if claude plugin validate .claude-plugin/plugin.json >/dev/null 2>&1 && claude plugin validate .claude-plugin/marketplace.json >/dev/null 2>&1; then ok "plugin manifests validate"; else bad "claude plugin validate"; fi
else
  echo "SKIP plugin manifests validate (no claude CLI)"
fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
