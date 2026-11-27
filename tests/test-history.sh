#!/usr/bin/env bash
# FEAT-008: progress-history.sh prints the three bars over time: one row per commit of the map or its
# plan sources where a number changed, oldest first, then the working tree when it differs.
# Builds a scratch git repository; nothing outside the temporary folder is touched.
cd "$(dirname "$0")/.." || exit 2
H="$(pwd)/plugin/skills/progress/scripts/progress-history.sh"
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }
if ! command -v git >/dev/null 2>&1; then
  echo "SKIP the history needs git, which this machine lacks"
  echo "0 passed, 0 failed, 1 skipped"
  [ -z "${CI:-}" ]; exit $?
fi
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
R="$tmp/proj"
mkdir "$R"
g() { git -C "$R" -c user.name=test -c user.email=test@example.invalid -c core.autocrlf=false "$@"; }
commit() { GIT_AUTHOR_DATE="$1T12:00:00" GIT_COMMITTER_DATE="$1T12:00:00" g commit -q -m "$2"; }

map() {  # map <marker of DOC-002>
  printf '# Progress Map\n\n- Plan: TODO.md\n\n## Documented\n\n- [x] **DOC-001** · M · First\n  - Source: TODO.md · Evidence: TODO.md\n- [%s] **DOC-002** · M · Second\n  - Source: TODO.md%s\n\n## Prospects\n\n- [?] **IDEA-001** · M · Third\n  - Why: because\n' "$1" "$2"
}
todo() { printf '# Roadmap\n\n- [%s] one\n- [%s] two\n- [%s] three\n- [%s] four\n' "$1" "$2" "$3" "$4"; }

g init -q
# c1, 10 January: plan 1/4, docs 50%% built, potential a third built (printed as 34%%: see the tie rule).
todo x ' ' ' ' ' ' > "$R/TODO.md"; map ' ' '' > "$R/PROGRESS.md"; echo readme > "$R/README.md"
g add TODO.md PROGRESS.md README.md; commit 2026-01-10 "c1 start"
# c2, the same day, plan only: 2/4.
todo x x ' ' ' ' > "$R/TODO.md"; g add TODO.md; commit 2026-01-10 "c2 second task"
# c3, 1 February: plan 4/4, DOC-002 built: docs 100%%, potential 67%%.
todo x x x x > "$R/TODO.md"; map x ' · Evidence: TODO.md' > "$R/PROGRESS.md"; g add TODO.md PROGRESS.md; commit 2026-02-01 "c3 all done"
# c4, 2 February: a commit that touches neither the map nor the plan.
echo more >> "$R/README.md"; g add README.md; commit 2026-02-02 "c4 readme"
# c5, 3 February: the plan file changes, its numbers do not.
printf '\nA closing note.\n' >> "$R/TODO.md"; g add TODO.md; commit 2026-02-03 "c5 note"
# The working tree adds a prospect that is not committed: potential 50%%.
printf -- '- [?] **IDEA-002** · M · Fourth\n  - Why: because\n' >> "$R/PROGRESS.md"

out="$(bash "$H" --ascii "$R/PROGRESS.md" 2>&1)"; rc=$?
rows() { printf '%s\n' "$1" | grep -E '^(20[0-9]{2}-[0-9]{2}-[0-9]{2}|now) '; }
col() { rows "$1" | awk -v c="$2" '{ printf "%s ", $c }'; }
show() { printf '%s\n' "$1"; }

if [ "$rc" -eq 0 ]; then ok "the history runs"; else bad "the history runs (exit $rc)"; show "$out"; fi
# 1. One row per commit where a number changed, oldest first, then the working tree.
if [ "$(col "$out" 1)" = "2026-01-10 2026-01-10 2026-02-01 now " ]; then ok "rows: c1, c2, c3 and the working tree"; else bad "rows are '$(col "$out" 1)'"; show "$out"; fi
c3="$(g log --format=%h -n 1 --grep='c3 all done')"
if [ "$(rows "$out" | awk 'NR == 3 { print $2 }')" = "$c3" ]; then ok "a row names its commit"; else bad "the third row names '$(rows "$out" | awk 'NR == 3 { print $2 }')', not $c3"; fi
if rows "$out" | grep -q "$(g log --format=%h -n 1 --grep='c4 readme')"; then bad "a commit outside the map and the plan is listed"; else ok "a commit that touches neither map nor plan is left out"; fi
if rows "$out" | grep -q "$(g log --format=%h -n 1 --grep='c5 note')"; then bad "a commit without a changed number is listed"; else ok "a commit whose numbers did not change collapses"; fi

# Four commits touch the map or the plan (c1, c2, c3, c5); c4 is not even looked at.
if printf '%s\n' "$out" | grep -q '^PROGRESS HISTORY  proj  (4 commits looked at)$'; then ok "only commits of the map or the plan are looked at (4)"; else bad "header: $(printf '%s\n' "$out" | head -n 1)"; fi

# 2. The percentages of each commit: plan done, docs built, potential built.
if [ "$(col "$out" 4)" = "25% 50% 100% 100% " ]; then ok "plan: 25, 50, 100, 100"; else bad "plan column: $(col "$out" 4)"; show "$out"; fi
if [ "$(col "$out" 7)" = "50% 50% 100% 100% " ]; then ok "docs: 50, 50, 100, 100"; else bad "docs column: $(col "$out" 7)"; fi
if [ "$(col "$out" 10)" = "34% 34% 67% 50% " ]; then ok "potential: 34 (a three-way tie rounds the first stage up), 34, 67, then 50 in the working tree"; else bad "potential column: $(col "$out" 10)"; fi
if [ "$(col "$out" 5)" = "1/4 2/4 4/4 4/4 " ]; then ok "plan tasks: 1/4, 2/4, 4/4"; else bad "plan tasks: $(col "$out" 5)"; fi
if [ "$(col "$out" 11)" = "3 3 3 4 " ]; then ok "potential items grow to 4 in the working tree"; else bad "potential items: $(col "$out" 11)"; fi
# The bars are the renderer's own: 12 cells, the same characters.
if [ "$(rows "$out" | awk 'NR == 1 { print $3, $6, $9 }')" = "###========= ######------ ####----...." ]; then ok "the first row draws the three bars"; else bad "bars of the first row: $(rows "$out" | awk 'NR == 1 { print $3, $6, $9 }')"; fi
if printf '%s\n' "$out" | grep -q '^PROGRESS HISTORY  proj '; then ok "the header names the project"; else bad "header"; show "$out"; fi

# 3. --daily keeps the last commit of each day.
daily="$(bash "$H" --ascii --daily "$R/PROGRESS.md" 2>&1)"
if [ "$(col "$daily" 1)" = "2026-01-10 2026-02-01 now " ] && [ "$(col "$daily" 4)" = "50% 100% 100% " ]; then ok "--daily: one row per day, the day's last state"; else bad "--daily rows '$(col "$daily" 1)' plan '$(col "$daily" 4)'"; show "$daily"; fi

# 4. --limit looks at the newest commits only.
lim="$(bash "$H" --ascii --limit 1 "$R/PROGRESS.md" 2>&1)"
if [ "$(col "$lim" 1)" = "2026-02-03 now " ]; then ok "--limit 1: the newest commit and the working tree"; else bad "--limit 1 rows '$(col "$lim" 1)'"; show "$lim"; fi

# 5. A clean working tree adds no row of its own.
g checkout -q -- PROGRESS.md
clean="$(bash "$H" --ascii "$R/PROGRESS.md" 2>&1)"
if [ "$(col "$clean" 1)" = "2026-01-10 2026-01-10 2026-02-01 " ]; then ok "a clean working tree adds no row"; else bad "clean rows '$(col "$clean" 1)'"; fi

# 6. It reads only: no file changes, no new commit, nothing left in the folder.
before="$(g status --porcelain; g rev-parse HEAD; ls -A "$R" | tr '\n' ' ')"
bash "$H" "$R/PROGRESS.md" >/dev/null 2>&1
if [ "$before" = "$(g status --porcelain; g rev-parse HEAD; ls -A "$R" | tr '\n' ' ')" ]; then ok "the repository is untouched"; else bad "the repository changed"; fi

# 7. A map in a sub-folder whose plan is one level up: the plan's commits are followed, each row
#    reads the plan of its own commit, and a clean tree adds no row.
S2="$tmp/sub"
mkdir -p "$S2/docs"
g2() { git -C "$S2" -c user.name=test -c user.email=test@example.invalid -c core.autocrlf=false "$@"; }
g2 init -q
printf '# Roadmap\n\n- [x] one\n- [ ] two\n' > "$S2/TODO.md"
printf '# Progress Map\n\n- Plan: ../TODO.md\n\n## Documented\n\n## Prospects\n' > "$S2/docs/PROGRESS.md"
g2 add TODO.md docs/PROGRESS.md
GIT_AUTHOR_DATE="2026-03-01T12:00:00" GIT_COMMITTER_DATE="2026-03-01T12:00:00" g2 commit -q -m "s1"
printf '# Roadmap\n\n- [x] one\n- [x] two\n' > "$S2/TODO.md"; g2 add TODO.md
GIT_AUTHOR_DATE="2026-03-02T12:00:00" GIT_COMMITTER_DATE="2026-03-02T12:00:00" g2 commit -q -m "s2"
sub="$(bash "$H" --ascii "$S2/docs/PROGRESS.md" 2>&1)"
if [ "$(col "$sub" 1)" = "2026-03-01 2026-03-02 " ] && [ "$(col "$sub" 5)" = "1/2 2/2 " ]; then ok "a plan one folder above the map is followed: 1/2, then 2/2"; else bad "sub-folder rows '$(col "$sub" 1)' plan '$(col "$sub" 5)'"; show "$sub"; fi

# 8. A "Plan:" entry cannot make a history row read a file outside the repository: not through
#    "..", not as an absolute path. The stray file sits exactly where "../../../" would lead from
#    the temporary copy of the map, and holds three finished tasks that must not be counted.
L="$tmp/leak"
mkdir -p "$L/repo" "$L/t"
gl() { git -C "$L/repo" -c user.name=test -c user.email=test@example.invalid -c core.autocrlf=false "$@"; }
gl init -q
printf '# Roadmap\n\n- [x] one\n- [ ] two\n' > "$L/repo/TODO.md"
printf -- '- [x] stray one\n- [x] stray two\n- [x] stray three\n' > "$L/t/leak.md"
printf '# Progress Map\n\n- Plan: TODO.md, ../../../leak.md, %s/t/leak.md\n\n## Documented\n\n## Prospects\n' "$L" > "$L/repo/PROGRESS.md"
gl add TODO.md PROGRESS.md
GIT_AUTHOR_DATE="2026-04-01T12:00:00" GIT_COMMITTER_DATE="2026-04-01T12:00:00" gl commit -q -m "l1"
leak="$(TMPDIR="$L/t" bash "$H" --ascii "$L/repo/PROGRESS.md" 2>&1)"
if [ "$(rows "$leak" | awk '$1 != "now" { print $5 }')" = "1/2" ]; then ok "a history row counts only files of the repository (1/2)"; else bad "the history row counts '$(rows "$leak" | awk '$1 != "now" { print $5 }')'"; show "$leak"; fi
if printf '%s\n' "$leak" | grep -q 'outside the repository'; then ok "and the output says that a plan source is outside the repository"; else bad "no note about the outside source"; show "$leak"; fi
if [ -z "$(ls -A "$L/t" | grep -v '^leak.md$')" ]; then ok "the temporary folder is removed"; else bad "left in the temporary folder: $(ls -A "$L/t" | tr '\n' ' ')"; fi

# 9. Without git, or without a map anywhere, it fails and says why.
mkdir "$tmp/plain"; map ' ' '' > "$tmp/plain/PROGRESS.md"
msg="$(GIT_CEILING_DIRECTORIES="$tmp" bash "$H" "$tmp/plain/PROGRESS.md" 2>&1)"; rc=$?
if [ "$rc" -eq 2 ] && printf '%s' "$msg" | grep -q 'not in a git repository'; then ok "a folder without git fails with exit 2"; else bad "no-git folder: exit $rc, '$msg'"; fi
msg="$(bash "$H" "$R/NOPE.md" 2>&1)"; rc=$?
if [ "$rc" -eq 2 ] && printf '%s' "$msg" | grep -q 'no map'; then ok "a map that never existed fails with exit 2"; else bad "missing map: exit $rc, '$msg'"; fi
msg="$(bash "$H" --bogus 2>&1)"; rc=$?
if [ "$rc" -eq 2 ]; then ok "an unknown option is a usage error"; else bad "unknown option: exit $rc"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
