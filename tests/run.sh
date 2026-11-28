#!/usr/bin/env bash
# Tests of the repository. Run from anywhere: bash tests/run.sh
# The skill ships no script, so there is no program to test here: what an agent does with the skill
# is tested by the trials (tests/trials/run.sh), which start an agent and are not run by this file.
# This file checks what can be checked without one: the layout, the manifests, the three shell
# examples the skill holds, and that the comparison the trials make is a real one.
cd "$(dirname "$0")/.." || exit 2
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }

# TASK-018: the skill is one Markdown file and nothing that runs comes with it. No file under
# plugin/skills is anything but Markdown, and none starts with #!.
odd="$(find plugin/skills -type f ! -name '*.md' | tr '\n' ' ')"
if [ -f plugin/skills/progress/SKILL.md ] && [ -z "$odd" ]; then ok "plugin/skills holds Markdown only"; else bad "plugin/skills holds other files: $odd"; fi
run=""; while IFS= read -r f; do
  if [ "$(head -c 2 "$f" | tr -d '\0')" = "#!" ]; then run="$run [$f]"; fi
done <<EOF
$(find plugin/skills -type f)
EOF
if [ -z "$run" ]; then ok "no file under plugin/skills starts with #!"; else bad "files that start with #!:$run"; fi
# The skill, the README and the manifests name no script file, and no argument but the ones the
# skill has. An argument is anything written --like-this, in any case; each file has its list of
# the ones it may hold (the skill: its three, git rev-parse --show-toplevel and the --ref of a
# planning command; the README: the three, and the --marketplace, --dry-run and --list of the
# commands it quotes). A script hidden in a Markdown file without a first line #! is not seen here.
flags() { tr -d '\r' < "$1" | grep -oiE '(^|[^-[:alnum:]])--[a-z][a-z-]*' | sed 's/^[^-]*//' | tr 'A-Z' 'a-z' | sort -u; }
# strange <file> <allowed flag>...   The flags of the file that are not among the allowed ones.
strange() { local f="$1" t out=""; shift; for t in $(flags "$f"); do case " $* " in *" $t "*) ;; *) out="$out $t" ;; esac; done; echo "$out"; }
scripts='scripts/|\.sh([^a-z]|$)|CLAUDE_SKILL_DIR|CLAUDE_PLUGIN_ROOT'
x="$(strange plugin/skills/progress/SKILL.md --show --prospect --depth --show-toplevel --ref)"
hits="$(tr -d '\r' < plugin/skills/progress/SKILL.md | grep -niE -- "$scripts" | cut -c1-80 | head -n 3 | tr '\n' ';')"
if [ -z "$x" ] && [ -z "$hits" ]; then ok "the skill names no script and no argument but its own"; else bad "the skill names:$x $hits"; fi
x="$(strange README.md --show --prospect --depth --marketplace --dry-run --list)"
hits="$(tr -d '\r' < README.md | grep -niE -- 'skills/progress/scripts|progress\.sh|progress-history|progress-rollup|issues-to-plan|CLAUDE_SKILL_DIR' | cut -c1-80 | head -n 3 | tr '\n' ';')"
if [ -z "$x" ] && [ -z "$hits" ]; then ok "the README names no script of the skill and no argument but the skill's"; else bad "the README names:$x $hits"; fi
x=""; for f in plugin/.claude-plugin/plugin.json plugin/plugin.json plugin/.codex-plugin/plugin.json .claude-plugin/marketplace.json .agents/plugins/marketplace.json; do
  if [ -n "$(strange "$f")" ] || tr -d '\r' < "$f" | grep -qiE -- "$scripts"; then x="$x $f"; fi
done
if [ -z "$x" ]; then ok "the manifests name no script and no argument"; else bad "manifests that name a script or an argument:$x"; fi
# The reference rows of the sample project are there for the trials, with all three bars.
if [ "$(grep -cE '^[123] (PLAN|DOCS|POTENTIAL) ' tests/expected/sample.txt)" -eq 3 ]; then ok "tests/expected/sample.txt holds the three bars of the sample project"; else bad "tests/expected/sample.txt does not hold the three bars"; fi

# TASK-022: the ledger trial has its sample project, a plan that is no checkbox list of work
# packages, and its references: the bar 1 rows and one line for each work package of the plan.
packs="$(tr -d '\r' < tests/fixtures/ledger/PLAN.md | grep -cE '^### WP-[0-9]+ ')"
if [ "$packs" -gt 0 ] && [ ! -e tests/fixtures/ledger/PROGRESS.md ] && [ "$(grep -cE '^WP-[0-9]+ (done|active|blocked|cancelled|open) ' tests/expected/ledger.plan)" -eq "$packs" ] && [ "$(grep -cE '^(1 PLAN|  [A-Za-z]).*[█▒]{8}' tests/expected/ledger.txt)" -eq 4 ]; then ok "the ledger sample has no map, and the references name its $packs work packages and the 4 rows of bar 1"
else bad "the ledger sample or its references: $packs work packages in PLAN.md"; fi

# TASK-019: the plugin is the folder plugin/, as in the owner's other skill repositories, and the
# tests are outside it, so that a plugin directory that accepts no code can take the folder. What
# the folder holds and that both marketplace files point at it is checked by tests/test-package.sh.
if [ -f plugin/skills/progress/SKILL.md ] && [ -f plugin/.claude-plugin/plugin.json ] && [ ! -e skills ] && [ ! -e plugin/tests ] && grep -q '"source": "\./plugin"' .claude-plugin/marketplace.json; then ok "the plugin is the folder plugin/, and the tests are outside it"
else bad "the plugin is not the folder plugin/, or tests are inside it"; fi

# FEAT-016, TASK-019: the folder plugin/ holds nothing that runs, its manifests agree,
# the skill keeps to the Agent Skills specification, and the README has an install line per agent.
pout="$(bash tests/test-package.sh 2>&1)"; prc=$?
if [ "$prc" -eq 0 ]; then ok "packages (tests/test-package.sh)"; else bad "packages: run bash tests/test-package.sh"; fi
if printf '%s\n' "$pout" | grep -q '^SKIP'; then echo "SKIP packages: $(printf '%s\n' "$pout" | grep -c '^SKIP') check(s) were not made (jq is missing)"; fi

# FIX-021: the three shell examples of the skill, taken out of SKILL.md and run, give the counts
# of the reference on the sample project and hold on files written to mislead them.
eout="$(bash tests/test-examples.sh 2>&1)"; erc=$?
if [ "$erc" -eq 0 ]; then ok "shell examples of the skill (tests/test-examples.sh)"; else bad "shell examples of the skill: run bash tests/test-examples.sh"; printf '%s\n' "$eout" | grep '^FAIL' | head -n 5 | sed 's/^/     /'; fi

# The trial harness parses, lists its cases and refuses a name it does not know; the trials
# themselves start an agent and are not run here.
bash tests/trials/run.sh no-such-case >/dev/null 2>&1; trc=$?
bash tests/trials/run.sh "show prospect" >/dev/null 2>&1; trc2=$?
if bash -n tests/trials/run.sh && [ "$(bash tests/trials/run.sh --list | tr '\n' ' ')" = "show prospect ledger " ] && [ "$trc" -eq 2 ] && [ "$trc2" -eq 2 ]; then ok "trial harness lists its cases and refuses an unknown name"; else bad "trial harness: --list, or an unknown name is not refused (exit $trc, $trc2)"; fi
# Its usage is its whole header comment, down to the last line.
if [ "$(bash tests/trials/run.sh | tr -d '\r' | tail -n 1)" = "tests/test-trials.sh uses it." ]; then ok "trial harness prints its whole usage"; else bad "trial harness: the usage is cut short"; fi

# TASK-018: the comparison of the show trial holds without an agent, on replies written by hand.
tout="$(bash tests/test-trials.sh 2>&1)"; trc3=$?
if [ "$trc3" -eq 0 ]; then ok "trial assertions (tests/test-trials.sh)"; else bad "trial assertions: run bash tests/test-trials.sh"; fi

# The plugin and marketplace manifests validate, when the Claude Code CLI is installed.
if command -v claude >/dev/null 2>&1; then
  if claude plugin validate plugin --strict >/dev/null 2>&1 && claude plugin validate .claude-plugin/marketplace.json >/dev/null 2>&1; then ok "plugin manifests validate"; else bad "claude plugin validate"; fi
else
  echo "SKIP plugin manifests validate (no claude CLI)"
fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
