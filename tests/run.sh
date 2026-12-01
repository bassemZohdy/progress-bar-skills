#!/usr/bin/env bash
# Tests of the repository. Run from anywhere: bash tests/run.sh
# The skill ships no script, so there is no program to test here. This file checks the layout, the
# manifests and the install routes.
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
# the ones it may hold (the skill: its two; the README: the two, and the --marketplace, --dry-run and
# --list of the commands it quotes). A script hidden in a Markdown file without a first line #! is not seen here.
flags() { tr -d '\r' < "$1" | grep -oiE '(^|[^-[:alnum:]])--[a-z][a-z-]*' | sed 's/^[^-]*//' | tr 'A-Z' 'a-z' | sort -u; }
# strange <file> <allowed flag>...   The flags of the file that are not among the allowed ones.
strange() { local f="$1" t out=""; shift; for t in $(flags "$f"); do case " $* " in *" $t "*) ;; *) out="$out $t" ;; esac; done; echo "$out"; }
scripts='scripts/|\.sh([^a-z]|$)|CLAUDE_SKILL_DIR|CLAUDE_PLUGIN_ROOT'
x="$(strange plugin/skills/progress/SKILL.md --refresh --vision)"
hits="$(tr -d '\r' < plugin/skills/progress/SKILL.md | grep -niE -- "$scripts" | cut -c1-80 | head -n 3 | tr '\n' ';')"
if [ -z "$x" ] && [ -z "$hits" ]; then ok "the skill names no script and no argument but its own"; else bad "the skill names:$x $hits"; fi
x="$(strange README.md --refresh --vision --marketplace --dry-run --list)"
hits="$(tr -d '\r' < README.md | grep -niE -- 'skills/progress/scripts|progress\.sh|CLAUDE_SKILL_DIR' | cut -c1-80 | head -n 3 | tr '\n' ';')"
if [ -z "$x" ] && [ -z "$hits" ]; then ok "the README names no script of the skill and no argument but the skill's"; else bad "the README names:$x $hits"; fi
x=""; for f in plugin/.claude-plugin/plugin.json plugin/plugin.json plugin/.codex-plugin/plugin.json .claude-plugin/marketplace.json .agents/plugins/marketplace.json; do
  if [ -n "$(strange "$f")" ] || tr -d '\r' < "$f" | grep -qiE -- "$scripts"; then x="$x $f"; fi
done
if [ -z "$x" ]; then ok "the manifests name no script and no argument"; else bad "manifests that name a script or an argument:$x"; fi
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

# FEAT-032.1: Bar 1 names the plan forms beyond a TODO.md tree, so a project that tracks its plan
# in issues, milestones or a ledger is not read as having no plan.
bar1="$(tr -d '\r' < plugin/skills/progress/SKILL.md | sed -n '/^## Bar 1/,/^## Bar 2/p')"
if printf '%s\n' "$bar1" | grep -qi 'issue' && printf '%s\n' "$bar1" | grep -qi 'milestone' && printf '%s\n' "$bar1" | grep -qi 'ledger'; then ok "Bar 1 names issue exports, milestone files and ledgers as plans"; else bad "Bar 1 does not name issue exports, milestone files and ledgers"; fi

# FIX-033: when every plan item is finished, Bar 1 says that nothing open is planned, so ~100% is
# not read as the project being finished.
if printf '%s\n' "$bar1" | grep -qi 'nothing open is planned'; then ok "Bar 1 says that nothing open is planned when the plan is finished"; else bad "Bar 1 does not say that nothing open is planned"; fi

# FEAT-032.2: Bar 2 names the doc forms beyond a README or a docs folder.
bar2="$(tr -d '\r' < plugin/skills/progress/SKILL.md | sed -n '/^## Bar 2/,/^## Bar 3/p')"
if printf '%s\n' "$bar2" | grep -qi 'wiki' && printf '%s\n' "$bar2" | grep -qi 'generated'; then ok "Bar 2 names a wiki and generated docs as docs"; else bad "Bar 2 does not name a wiki and generated docs"; fi

# FIX-036: when the folder holds no code, Bar 2 says so and marks a capability built only where a plan
# file or the changelog marks it done, so every run and every agent gives the same answer.
if printf '%s\n' "$bar2" | grep -qi 'no code'; then ok "Bar 2 says what to do when the folder holds no code"; else bad "Bar 2 does not say what to do when the folder holds no code"; fi

# FEAT-032.3: the skill orders the places for saved results: a features table or roadmap list, a
# status doc the project already has, a short list added to the README with the user's yes, else none.
rem="$(tr -d '\r' < plugin/skills/progress/SKILL.md | sed -n '/^## Remembering sizes/,$p')"
if printf '%s\n' "$rem" | grep -qi 'status doc' && printf '%s\n' "$rem" | grep -qi 'add a short'; then ok "the skill orders the places where results are saved"; else bad "the skill does not order the places where results are saved"; fi

# FEAT-032.4: the skill names the forms the bars take, by where they will be seen.
top="$(tr -d '\r' < plugin/skills/progress/SKILL.md | sed -n '1,/^## Calls/p')"
if printf '%s\n' "$top" | grep -qi 'chat' && printf '%s\n' "$top" | grep -qi 'readme' && printf '%s\n' "$top" | grep -qi 'pull request' && printf '%s\n' "$top" | grep -qi 'status line'; then ok "the skill names chat, README, pull request and status line as output forms"; else bad "the skill does not name the four output forms"; fi

# FEAT-032.5: every bar is followed by a source line naming the files and counts it came from.
if printf '%s\n' "$top" | grep -qi 'source line'; then ok "the skill requires a source line under each bar"; else bad "the skill does not require a source line under each bar"; fi

# TASK-041: sizes come from anchors on what the item is in its file, not judgment, so two runs
# tag the same file alike; when two anchors could apply, the smaller wins.
if printf '%s\n' "$top" | grep -qi 'not judgment' && printf '%s\n' "$top" | grep -qi 'take the smaller'; then ok "the skill anchors sizes to what the item is in its file"; else bad "the skill does not anchor sizes to what the item is in its file"; fi

# TASK-041: a saved tag wins on every later run and is never re-sized, so once tagged, the bar
# is a count and not a judgment.
if printf '%s\n' "$rem" | grep -qi 'never re-sizes a tagged capability'; then ok "the skill says a saved tag wins and is never re-sized"; else bad "the skill does not say a saved tag wins and is never re-sized"; fi

# TASK-041: the vision bar shows its items with their tags and lets the user correct any tag
# before the bar is shown or saved, so the vision figures are checkable, not the agent's alone.
bar3="$(tr -d '\r' < plugin/skills/progress/SKILL.md | sed -n '/^## Bar 3/,/^## Remembering sizes/p')"
if printf '%s\n' "$bar3" | grep -qi 'let the user correct any tag'; then ok "the vision bar lets the user correct its tags"; else bad "the vision bar does not let the user correct its tags"; fi

# TASK-042: the trial is repeatable in the repository: a sample project, a protocol, and a
# recorded run file with a results table, so the uplift claim can be checked and run again.
if [ -f tests/sample/README.md ] && [ -f tests/sample/TODO.md ] && [ -f tests/trial.md ]; then
  ok "the sample project and the trial protocol are checked in"
else
  bad "tests/sample or tests/trial.md is missing"
fi
trial="$(find tests -maxdepth 1 -name 'trial-*.md' | head -n 1)"
if [ -n "$trial" ] && tr -d '\r' < "$trial" | grep -q '| Agent | Mode |'; then
  ok "a recorded trial with a results table exists ($trial)"
else
  bad "no recorded trial with a results table under tests/"
fi

# TASK-034: the README holds a Features list with a size tag on each built capability, so a plain
# /progress can show the saved results with no new analysis.
feat="$(tr -d '\r' < README.md | sed -n '/^## Features/,/^## [^F]/p')"
if [ "$(printf '%s\n' "$feat" | grep -c '(\(S\|M\|L\) · built · 20')" -ge 11 ]; then ok "the README has a Features list with at least 11 tagged built capabilities"; else bad "the README has no Features list with 11 tagged built capabilities"; fi

# TASK-035: the README tells users of 0.1.0 that its PROGRESS.md map is no longer read.
if tr -d '\r' < README.md | grep -q 'PROGRESS\.md.*no longer read'; then ok "the README says the 0.1.0 PROGRESS.md map is no longer read"; else bad "the README has no note on the 0.1.0 PROGRESS.md map"; fi

# TASK-037: the README has a line, starting "Tried on", that names the agents the skill was run in and
# those it could not be run in, so a reader knows what was checked.
tried="$(tr -d '\r' < README.md | grep -m1 'Tried on')"
if [ -n "$tried" ] && (for a in 'Claude Code' Codex Gemini Copilot; do printf '%s\n' "$tried" | grep -q "$a" || exit 1; done); then ok "the README says in which agents the skill was run"; else bad "the README has no 'Tried on' line naming Claude Code, Codex, Gemini and Copilot"; fi

# TASK-038: the open Roadmap line is tagged planned (it sits in a section that says so), and the Plan
# line above the Features list does not say that nothing open is planned while that line is open.
road="$(tr -d '\r' < README.md | sed -n '/^## Roadmap/,/^## [^R]/p')"
if printf '%s\n' "$road" | grep -q '(L · planned · 20' && ! tr -d '\r' < README.md | grep -q '^Plan ~.*nothing open is planned'; then ok "the Roadmap line is tagged planned and the Plan line shows it as open"; else bad "the Roadmap line is not tagged planned, or the Plan line says nothing open is planned"; fi

# TASK-039: the README does not say that the npx skills command was not run, since it was, and it says
# that skills.sh lists the skill.
if ! tr -d '\r' < README.md | grep -q 'npx skills. commands follow their documentation and were not run' && tr -d '\r' < README.md | grep -q 'skills.sh lists it'; then ok "the README says the npx skills install was run and skills.sh lists the skill"; else bad "the README still says the npx skills command was not run, or does not say skills.sh lists the skill"; fi

# The plugin and marketplace manifests validate, when the Claude Code CLI is installed.
if command -v claude >/dev/null 2>&1; then
  if claude plugin validate plugin --strict >/dev/null 2>&1 && claude plugin validate .claude-plugin/marketplace.json >/dev/null 2>&1; then ok "plugin manifests validate"; else bad "claude plugin validate"; fi
else
  echo "SKIP plugin manifests validate (no claude CLI)"
fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
