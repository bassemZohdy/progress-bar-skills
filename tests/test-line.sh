#!/usr/bin/env bash
# FEAT-010: progress.sh --line prints the three bars on one line, 8 cells each: for a shell prompt,
# a tmux bar or a status line. Checked on the fixtures.
cd "$(dirname "$0")/.." || exit 2
S=plugin/skills/progress/scripts/progress.sh
F=tests/fixtures
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }

# What the line must hold: project, then per bar its name, the cells and the percentage done or
# built of the root row that progress.sh prints at the same width.
expect() {  # expect <map> <width> [--ascii]
  bash "$S" --depth 0 --width "$2" $3 "$1" | LC_ALL=C awk -v mid="$4" '
    NR == 1 { project = $2 }
    function seg(name) { return ($3 ~ /^(no|not|nothing)$/) ? name " -" : name " " $3 " " $4 }
    /^1 PLAN / { a = seg("plan") }
    /^2 DOCS / { b = seg("docs") }
    /^3 POTENTIAL / { c = seg("potential") }
    END { print project "  " a " " mid " " b " " mid " " c }'
}

M="$F/sample/PROGRESS.md"
line="$(bash "$S" --line --ascii "$M")"; rc=$?
nlines="$(bash "$S" --line --ascii "$M" | wc -l | tr -d ' ')"
if [ "$rc" -eq 0 ] && [ "$nlines" = 1 ] && [ -n "$line" ]; then ok "--line prints exactly one line"; else bad "--line prints $nlines lines (exit $rc)"; fi
if [ "$line" = "$(expect "$M" 8 --ascii '·')" ]; then ok "the line carries the three root rows at 8 cells: $line"; else bad "line '$line', expected '$(expect "$M" 8 --ascii '·')'"; fi
# Pinned once to a literal, so that a change of both sides together would show.
if [ "$line" = "sample  plan #####=== 60% · docs ##===--- 26% · potential #==--... 20%" ]; then ok "and it is the known line of the sample"; else bad "the sample line is '$line'"; fi

# The default characters, and another width.
uni="$(bash "$S" --line "$M")"
if [ "$uni" = "$(expect "$M" 8 '' '·')" ] && printf '%s' "$uni" | grep -q '█'; then ok "the default line uses the block characters"; else bad "default line '$uni'"; fi
w12="$(bash "$S" --line --ascii --width 12 "$M")"
if [ "$w12" = "$(expect "$M" 12 --ascii '·')" ]; then ok "--width 12 is respected"; else bad "--width 12 gives '$w12'"; fi

# A bar with nothing prints a dash: a project without a map, and a folder with nothing at all.
r="$(bash "$S" --line --ascii "$F/roadmap/PROGRESS.md")"
if [ "$r" = "roadmap  plan ####==== 50% · docs - · potential -" ]; then ok "no map: docs and potential are dashes"; else bad "roadmap line '$r'"; fi
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/empty"
e="$(bash "$S" --line "$tmp/empty/PROGRESS.md")"; rc=$?
if [ "$rc" -eq 0 ] && [ "$e" = "empty  plan - · docs - · potential -" ]; then ok "nothing at all: three dashes, still one line and exit 0"; else bad "empty line '$e' (exit $rc)"; fi

# It is one output among others: not with --json or --html; --check wins; other flags do not add lines.
for other in --json --html; do
  bash "$S" --line "$other" "$M" > /dev/null 2>&1; rc=$?
  if [ "$rc" -eq 2 ]; then ok "--line with $other is refused"; else bad "--line with $other: exit $rc"; fi
done
if [ "$(bash "$S" --check --line "$M")" = "$(bash "$S" --check "$M")" ]; then ok "--check ignores --line"; else bad "--check with --line differs"; fi
if [ "$(bash "$S" --line --ascii --items --depth 3 "$M")" = "$line" ]; then ok "--items and --depth do not change the line"; else bad "--items or --depth changed the line"; fi
# Without --line a bar keeps its 24 cells, in the text and whatever --line did to the default.
if [ "$(bash "$S" "$M")" = "$(cat tests/expected/sample.txt)" ] && [ "$(bash "$S" --ascii --depth 1 "$M")" = "$(cat tests/expected/sample-ascii-depth1.txt)" ]; then ok "the normal output is unchanged"; else bad "the normal output changed"; fi

# A malformed map still gives one line, with the problem said at its end.
b="$(bash "$S" --line --ascii "$F/bad/PROGRESS.md")"
if [ "$(bash "$S" --line --ascii "$F/bad/PROGRESS.md" | wc -l | tr -d ' ')" = 1 ] && printf '%s' "$b" | grep -qE ' · map: [0-9]+ format problems$'; then ok "a malformed map is flagged at the end of the line"; else bad "malformed map line '$b'"; fi
if printf '%s' "$line" | grep -q 'format problem'; then bad "a clean map is flagged"; else ok "a clean map is not flagged"; fi

# Bad usage is exit 2 with nothing on stdout, so a prompt shows nothing rather than an error text.
for args in "--line --width 7" "--line --width"; do
  o="$(bash "$S" $args "$M" 2>/dev/null)"; rc=$?
  if [ "$rc" -eq 2 ] && [ -z "$o" ]; then ok "'$args' is a usage error with empty output"; else bad "'$args': exit $rc, output '$o'"; fi
done

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
