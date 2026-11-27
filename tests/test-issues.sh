#!/usr/bin/env bash
# FEAT-001: plugin/skills/progress/scripts/issues-to-plan.sh turns the tab-separated output of
#   gh issue list --state all --limit 500 --json number,state,stateReason,milestone,title \
#     --jq '.[] | [.number, .state, (.stateReason // ""), (.milestone.title // ""), .title] | @tsv'
# into the "## Plan" section of a progress map. No network: the issue list is a fixture written here.
cd "$(dirname "$0")/.." || exit 2
T=plugin/skills/progress/scripts/issues-to-plan.sh
S=plugin/skills/progress/scripts/progress.sh
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# number, state, stateReason, milestone, title. gh escapes a tab inside a title as \t.
{
  printf '12\tCLOSED\tCOMPLETED\tv1.0\tParser\n'
  printf '13\tCLOSED\tCOMPLETED\tv1.0\tPrinter with · colours\n'
  printf '14\tOPEN\t\tv1.0\tWide characters\n'
  printf '15\tCLOSED\tNOT_PLANNED\tv1.0\tDropped idea\n'
  printf '16\tOPEN\t\tv1.1\tPlugins\n'
  printf '17\tOPEN\t\t\tDocs site\n'
  printf '18\tCLOSED\tCOMPLETED\tv1.1\tManifest\\twith a tab\n'
} > "$tmp/issues.tsv"

cat > "$tmp/want.md" <<'EOF'
## 🗺️ Plan

Transcribed from GitHub issues.

### v1.0

- [x] **GH-12** Parser
- [x] **GH-13** Printer with - colours
- [ ] **GH-14** Wide characters
- [-] **GH-15** Dropped idea

### v1.1

- [ ] **GH-16** Plugins
- [x] **GH-18** Manifest with a tab

### No milestone

- [ ] **GH-17** Docs site
EOF

# 1. The section: one group per milestone in order of first appearance, issues without one last.
bash "$T" < "$tmp/issues.tsv" > "$tmp/got.md" 2> "$tmp/err.txt"; rc=$?
if [ "$rc" -eq 0 ] && cmp -s "$tmp/got.md" "$tmp/want.md"; then ok "issue list becomes a Plan section"
else bad "issue list becomes a Plan section (exit $rc)"; diff "$tmp/got.md" "$tmp/want.md" | head -20; cat "$tmp/err.txt"; fi

# 2. In a map, that section is bar 1: a sub-section per milestone, closed issues done, not-planned ones uncounted.
{
  printf '# Progress Map\n\n- Plan: none\n- Updated: 2026-11-27\n\n'
  cat "$tmp/got.md"
  printf '\n## Documented\n\n## Prospects\n'
} > "$tmp/PROGRESS.md"
bars="$(bash "$S" --ascii --depth 1 "$tmp/PROGRESS.md")"
row() { printf '%s\n' "$bars" | grep -E "^ *$1 " | sed -e 's/^ *//' -e 's/  */ /g'; }
check_row() {
  if [ "$(row "$1")" = "$2" ]; then ok "bar 1 row: $1"; else bad "bar 1 row: $1, got '$(row "$1")'"; fi
}
check_row '1 PLAN' '1 PLAN ############============ 50% 3/6 tasks done'
check_row 'v1\.0' 'v1.0 ################======== 67% 2/3'
check_row 'v1\.1' 'v1.1 ############============ 50% 1/2'
check_row 'No milestone' 'No milestone ======================== 0% 0/1'
if bash "$S" --check "$tmp/PROGRESS.md" | grep -q '^check: ok (0 map items, 6 plan tasks'; then ok "the map passes the check"; else bad "the map passes the check"; fi

# 3. A state the script does not know fails, names the line and prints no section.
printf '12\tCLOSED\tCOMPLETED\tv1.0\tParser\n19\tMERGED\t\tv1.0\tNot an issue state\n' > "$tmp/unknown.tsv"
out="$(bash "$T" < "$tmp/unknown.tsv" 2> "$tmp/err.txt")"; rc=$?
if [ "$rc" -ne 0 ] && [ -z "$out" ] && grep -q 'line 2' "$tmp/err.txt" && grep -q 'MERGED' "$tmp/err.txt"; then ok "an unknown state fails"
else bad "an unknown state fails (exit $rc)"; fi

# 4. A line with too few columns fails too. So does an empty list: that is what a failed gh leaves on the
#    pipe, and an empty section would wipe the plan the map had.
printf '12\tCLOSED\n' > "$tmp/short.tsv"
if bash "$T" < "$tmp/short.tsv" > /dev/null 2>&1; then bad "a short line fails"; else ok "a short line fails"; fi
out="$(bash "$T" < /dev/null 2> "$tmp/err.txt")"; rc=$?
if [ "$rc" -ne 0 ] && [ -z "$out" ] && grep -q 'no issues' "$tmp/err.txt"; then ok "an empty list fails and prints no section"
else bad "an empty list fails and prints no section (exit $rc)"; fi

# 5. A backslash in a title survives (jq @tsv writes it as two), and a milestone that is itself
#    called "No milestone" shares the group of the issues without one instead of doubling it.
{
  printf '20\tOPEN\t\tNo milestone\tKeep C:\\\\temp and a literal \\\\n\n'
  printf '21\tOPEN\t\t\tNo milestone at all\n'
} > "$tmp/edge.tsv"
got="$(bash "$T" < "$tmp/edge.tsv" 2>&1)"
want='## 🗺️ Plan

Transcribed from GitHub issues.

### No milestone

- [ ] **GH-20** Keep C:\temp and a literal \n
- [ ] **GH-21** No milestone at all'
if [ "$got" = "$want" ]; then ok "backslashes and a milestone named No milestone"; else bad "backslashes and a milestone named No milestone"; printf '%s\n' "$got"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
