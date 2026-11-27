#!/usr/bin/env bash
# FEAT-004: progress.sh --items lists, under each sub-section, the tasks and capabilities it counts:
# the cell character of the stage, the ID and the title. Checked on tests/fixtures/sample.
cd "$(dirname "$0")/.." || exit 2
S=plugin/skills/progress/scripts/progress.sh
M=tests/fixtures/sample/PROGRESS.md
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }

out="$(bash "$S" --ascii --items "$M")"
plain="$(bash "$S" --ascii "$M")"
# The block of one bar: from its root row to the next blank line.
bar() { printf '%s\n' "$out" | awk -v name="$1" 'index($0, name " ") == 1 { on = 1 } on && $0 == "" { on = 0 } on { print }'; }
# How often an ID is listed as an item (cell character, space, ID, space) in a block.
times() { printf '%s\n' "$1" | grep -cE "^ +[#=.-] $2( |\$)"; }
# The row or item line that precedes the first line matching $2 and is a sub-section row.
section_of() { printf '%s\n' "$1" | awk -v pat="$2" '$0 ~ pat { print last; exit } $0 !~ /^ +[#=.-] / { last = $1; if ($2 !~ /^[#=.-]+$/) last = last " " $2 }'; }

b1="$(bar '1 PLAN')"; b2="$(bar '2 DOCS')"; b3="$(bar '3 POTENTIAL')"

# 1. Every counted item appears once, in the bar that counts it first; the dropped one nowhere.
miss=""
for id in DOC-001 DOC-002 DOC-003 DOC-004 DOC-005 DOC-006 DOC-007 DOC-008 DOC-009 DOC-010; do
  [ "$(times "$b2" "$id")" = 1 ] || miss="$miss $id"
done
for id in IDEA-001 IDEA-002 IDEA-003 IDEA-005; do
  [ "$(times "$b3" "$id")" = 1 ] || miss="$miss $id"
done
if [ -z "$miss" ]; then ok "every map item is listed once"; else bad "map items not listed exactly once:$miss"; fi
if [ "$(times "$out" 'IDEA-004')" = 0 ]; then ok "the dropped item is listed nowhere"; else bad "the dropped IDEA-004 is listed"; fi
if [ "$(times "$b3" 'DOC-[0-9]+')" = 0 ]; then ok "bar 3 does not repeat the documented items"; else bad "bar 3 repeats documented items"; fi

# 2. Bar 1 lists the leaf tasks and the shipped entries, not the parent task.
miss=""
for id in FEAT-004.1 FEAT-004.2 FEAT-004.3 FIX-005 FEAT-006 FEAT-001 FEAT-002 FIX-003; do
  [ "$(times "$b1" "$id")" = 1 ] || miss="$miss $id"
done
if [ -z "$miss" ]; then ok "every plan task is listed once"; else bad "plan tasks not listed exactly once:$miss"; fi
if [ "$(times "$b1" 'FEAT-004')" = 0 ]; then ok "a parent task is a sub-section, not an item"; else bad "the parent FEAT-004 is listed as an item"; fi

# Once means once in the whole output, not once per bar.
twice=""
for id in DOC-001 DOC-002 DOC-003 DOC-004 DOC-005 DOC-006 DOC-007 DOC-008 DOC-009 DOC-010 IDEA-001 IDEA-002 IDEA-003 IDEA-005 \
          FEAT-004.1 FEAT-004.2 FEAT-004.3 FIX-005 FEAT-006 FEAT-001 FEAT-002 FIX-003; do
  [ "$(times "$out" "$id")" = 1 ] || twice="$twice $id"
done
if [ -z "$twice" ]; then ok "no item is listed in a second bar"; else bad "listed more or less than once overall:$twice"; fi

# A title with the field separator stays whole, a long title keeps its suffix, a changelog entry is
# cut at its fields and not at an abbreviation, and a cancelled task is listed nowhere.
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
long="A title that is long enough to be cut because it goes on and on and on and on and on and on and on and on and on and on"
{
  printf '# Plan\n\n## Now\n\n- [ ] Title · with a middle dot\n- [!] %s\n- [-] Cancelled task\n- [-] Cancelled parent\n  - [ ] Child of a cancelled parent\n' "$long"
} > "$tmp/TODO.md"
printf '# Changelog\n\n## [Unreleased]\n\n- Fixed a crash, e.g. on start. Validated: `make test`.\n- **FEAT-010** (feat): Thing; Includes: FEAT-010.1, FEAT-010.2.\n' > "$tmp/CHANGELOG.md"
printf '# Progress Map\n\n- Plan: TODO.md, CHANGELOG.md\n\n## Documented\n\n## Prospects\n' > "$tmp/PROGRESS.md"
edge="$(bash "$S" --ascii --items "$tmp/PROGRESS.md")"
has() { if printf '%s\n' "$edge" | grep -qE -- "$1"; then ok "$2"; else bad "$2"; printf '%s\n' "$edge" | grep -E '^ +[#=.-] '; fi; }
has '^ +=  ?Title · with a middle dot$' "a title with the field separator stays whole"
has '^ += A title that is long enough.*~ \(blocked\)$' "a long title is cut before its suffix"
has '^ +# Fixed a crash, e\.g\. on start$' "an entry is not cut at an abbreviation"
has '^ +# FEAT-010 Thing \(2 tasks\)$' "an entry is cut at its Includes field"
if printf '%s\n' "$edge" | grep -qiE 'cancelled'; then bad "a cancelled task or its child is listed"; else ok "cancelled tasks are listed nowhere"; fi

# 3. An item sits under its own sub-section.
place() { if [ "$(section_of "$1" "$2")" = "$3" ]; then ok "$4"; else bad "$4: found under '$(section_of "$1" "$2")'"; fi; }
place "$b2" ' DOC-003 ' 'Notes' "DOC-003 is under Notes"
place "$b2" ' DOC-007 ' 'Sync' "DOC-007 is under Sync"
place "$b2" ' DOC-008 ' 'Conflicts' "DOC-008 is under the nested Conflicts"
place "$b3" ' IDEA-003 ' 'Integrations' "IDEA-003 is under Integrations"
place "$b1" ' FIX-005 ' 'main' "FIX-005 is under the lane main"
place "$b1" ' FEAT-001 ' 'shipped (unreleased)' "FEAT-001 is under shipped"

# 4. The cell character says the stage, and the title is printed.
line() { printf '%s\n' "$out" | grep -E "^ +[#=.-] $1 " | sed 's/^ *//'; }
want() { if [ "$(line "$1")" = "$2" ]; then ok "item line of $1"; else bad "item line of $1: '$(line "$1")'"; fi; }
want DOC-001 '# DOC-001 Create, edit and delete notes from the command line'
want DOC-006 '= DOC-006 Sync notes between devices'
want DOC-003 '- DOC-003 Attach files to a note'
want IDEA-001 '. IDEA-001 Shared notebooks for teams'
want IDEA-005 '# IDEA-005 Shell completion'
want FEAT-004.1 '# FEAT-004.1 Change log per note'
want FEAT-004.2 '= FEAT-004.2 Merge concurrent edits (active)'
want FIX-005 '= FIX-005 Search crashes on an empty index (blocked)'
want FEAT-001 '# FEAT-001 Create, edit and delete notes (3 tasks)'

# 5. Without the item lines the output is the plain output, and --depth 0 hangs every item on its bar.
if [ "$(printf '%s\n' "$out" | grep -vE '^ +[#=.-] ')" = "$plain" ]; then ok "--items only adds lines"; else bad "--items changed other lines"; fi
flat="$(bash "$S" --ascii --items --depth 0 "$M")"
if [ "$(printf '%s\n' "$flat" | grep -cE '^ +[#=.-] ')" = "$(printf '%s\n' "$out" | grep -cE '^ +[#=.-] ')" ]; then ok "--depth 0 keeps every item"; else bad "--depth 0 loses items"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
