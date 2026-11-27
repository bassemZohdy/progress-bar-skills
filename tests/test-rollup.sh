#!/usr/bin/env bash
# FEAT-009: progress-rollup.sh prints one row per project with its three bars, for the folders or
# maps given on the command line, and a total line. Checked on the three fixture projects.
cd "$(dirname "$0")/.." || exit 2
U=plugin/skills/progress/scripts/progress-rollup.sh
S=plugin/skills/progress/scripts/progress.sh
F=tests/fixtures
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
show() { printf '%s\n' "$1"; }

out="$(bash "$U" --ascii "$F/sample" "$F/roadmap" "$F/snapshot" 2>&1)"; rc=$?
if [ "$rc" -eq 0 ]; then ok "the roll-up runs"; else bad "the roll-up runs (exit $rc)"; show "$out"; fi
prow() { printf '%s\n' "$out" | grep -E "^$1 "; }

# 1. One row per project, in the order given.
if [ "$(printf '%s\n' "$out" | grep -E '^(sample|roadmap|snapshot) ' | awk '{ printf "%s ", $1 }')" = "sample roadmap snapshot " ]; then ok "one row per project, in the order given"; else bad "project rows"; show "$out"; fi

# 2. A row carries what the project prints alone: for each bar the cells, the percentage done or
#    built, and the tasks done (plan) or the number of items (docs, potential).
alone() {  # alone <folder> <bar name> -> "<cells> <pct> <detail>"
  (cd "$1" && bash "$OLDPWD/$S" --ascii --depth 0 --width 12) | awk -v n="$2" 'index($0, n " ") == 1 {
    if ($3 ~ /^(no|not|nothing)$/) { print "-"; exit }
    d = (n == "1 PLAN") ? $5 : $(NF - 1); print $3, $4, d; exit }'
}
want() { if [ "$(prow "$1" | awk -v c="$2" '{ print $c, $(c + 1), $(c + 2) }')" = "$3" ]; then ok "$4"; else bad "$4: row has '$(prow "$1" | awk -v c="$2" '{ print $c, $(c + 1), $(c + 2) }')', alone it prints '$3'"; fi; }
want sample 2 "$(alone "$F/sample" '1 PLAN')" "sample: plan as alone (#######===== 60% 6/10)"
want sample 5 "$(alone "$F/sample" '2 DOCS')" "sample: docs as alone"
want sample 8 "$(alone "$F/sample" '3 POTENTIAL')" "sample: potential as alone"
want snapshot 2 "$(alone "$F/snapshot" '1 PLAN')" "snapshot: plan as alone"
want snapshot 8 "$(alone "$F/snapshot" '3 POTENTIAL')" "snapshot: potential as alone"
if [ "$(alone "$F/sample" '1 PLAN')" = "#######===== 60% 6/10" ]; then ok "the comparison is against real numbers"; else bad "alone() gave '$(alone "$F/sample" '1 PLAN')'"; fi

# 3. A project without a map shows its plan and nothing for the other two bars.
if [ "$(prow roadmap | awk '{ print $2, $3, $4, $5, $6, NF }')" = "######====== 50% 3/6 - - 6" ]; then ok "a project without a map shows only its plan"; else bad "roadmap row: $(prow roadmap)"; fi

# 4. The total adds tasks and size weights across the projects, not their percentages:
#    plan 6+3+2 of 10+6+4; docs built 5+2 of 19+5; potential built 6+2 of 30+5.
tot="$(printf '%s\n' "$out" | grep -E '^TOTAL ')"
has() { if printf '%s' "$tot" | grep -qF -- "$1"; then ok "$2"; else bad "$2: total line is '$tot'"; fi; }
has '3 projects' "the total counts the projects"
has 'plan 11/20 tasks (55%)' "total plan: 11/20 tasks (55%)"
has 'docs 29% built of 13 items' "total docs: 29% built of 13 items"
has 'potential 23% built of 17 items' "total potential: 23% built of 17 items"
# The docs and potential totals come from the projects that have a map; the output says how many lack one.
if printf '%s\n' "$out" | grep -q '^1 of 3 projects without a map'; then ok "projects without a map are counted in a note"; else bad "no note about the project without a map"; show "$out"; fi
all="$(bash "$U" --ascii "$F/sample" "$F/snapshot" 2>&1)"
if printf '%s\n' "$all" | grep -q 'without a map'; then bad "a note appears although every project has a map"; else ok "no note when every project has a map"; fi

# 5. A map path works like its folder, and a missing folder is reported without stopping the rest.
one="$(bash "$U" --ascii "$F/sample/PROGRESS.md" "$tmp/nowhere" "$F/roadmap" 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$one" | grep -qE '^sample +#######===== +60% 6/10' && printf '%s\n' "$one" | grep -qE '^nowhere +\(not found\)$' && printf '%s\n' "$one" | grep -qE '^roadmap '; then ok "a map path works, a missing folder is reported, the rest still prints"; else bad "map path and missing folder (exit $rc)"; show "$one"; fi
if printf '%s\n' "$one" | grep -E '^TOTAL ' | grep -q '2 projects'; then ok "a missing folder is not counted in the total"; else bad "total with a missing folder: $(printf '%s\n' "$one" | grep -E '^TOTAL ')"; fi

# 6. Nothing to show is an error: no argument, or only missing folders.
bash "$U" > /dev/null 2>&1; rc=$?
if [ "$rc" -eq 2 ]; then ok "no argument is a usage error"; else bad "no argument: exit $rc"; fi
bash "$U" "$tmp/nowhere" > /dev/null 2>&1; rc=$?
if [ "$rc" -eq 2 ]; then ok "only missing folders exit 2"; else bad "only missing folders: exit $rc"; fi

# 7. Names with a space, and two folders with the same name, each get their own row.
mkdir -p "$tmp/my project" "$tmp/a/app" "$tmp/b/app"
cp "$F/roadmap/ROADMAP.md" "$tmp/my project/"; cp "$F/roadmap/ROADMAP.md" "$tmp/a/app/"; cp "$F/sample/TODO.md" "$F/sample/CHANGELOG.md" "$tmp/b/app/"
odd="$(bash "$U" --ascii "$tmp/my project" "$tmp/a/app" "$tmp/b/app" 2>&1)"
if printf '%s\n' "$odd" | grep -qE '^my project +######====== +50% 3/6' && [ "$(printf '%s\n' "$odd" | grep -cE '^app ')" = 2 ] && printf '%s\n' "$odd" | grep -qE '^app +#######===== +60% 6/10'; then ok "a name with a space and two folders of one name"; else bad "odd names"; show "$odd"; fi

# 8. The columns hold for a long name, a name that is not ASCII and a large task count; a project
#    named twice is one row; a stray file in a glob is skipped; a target may start with a dash.
long="a-project-with-a-name-that-is-much-longer-than-the-column-cap"
mkdir -p "$tmp/w/$long" "$tmp/w/café-проект" "$tmp/w/big" "$tmp/w/-dash"
for d in "$long" "café-проект" "-dash"; do cp "$F/roadmap/ROADMAP.md" "$tmp/w/$d/"; done
{ echo "# Roadmap"; echo; i=0; while [ "$i" -lt 1500 ]; do if [ "$i" -lt 1234 ]; then echo "- [x] t$i"; else echo "- [ ] t$i"; fi; i=$((i + 1)); done; } > "$tmp/w/big/ROADMAP.md"
echo "not a map" > "$tmp/w/stray.txt"
wide="$(cd "$tmp/w" && bash "$OLDPWD/$U" --ascii "$long" "café-проект" big ./big big/ stray.txt -- -dash 2>&1)"
# The first bar starts in the same column in every project row, counted in characters (the bytes that
# do not continue a UTF-8 character): the name is cut and padded by characters, not by bytes.
starts="$(printf '%s\n' "$wide" | grep -E ' [0-9]+% [0-9]+/[0-9]+' | LC_ALL=C awk '
  BEGIN { for (i = 128; i <= 191; i++) CONT = CONT sprintf("%c", i) }
  { match($0, /[#=]+ +[0-9]+% /); n = 0; for (i = 1; i < RSTART; i++) if (index(CONT, substr($0, i, 1)) == 0) n++; print n }' | sort -u | tr '\n' ' ')"
if [ "$starts" = "34 " ]; then ok "every row starts its first bar in the same column (after 32 for the name and 2 spaces)"; else bad "the first bar starts in columns: $starts"; show "$wide"; fi
if printf '%s\n' "$wide" | grep -qE '^a-project-with-a-name-that-is-m~  ######====== +50% 3/6'; then ok "a long name is cut to the column"; else bad "long name row"; show "$wide"; fi
if printf '%s\n' "$wide" | grep -q '^café-проект  *######======'; then ok "a name that is not ASCII is printed whole"; else bad "non-ASCII name row"; show "$wide"; fi
if printf '%s\n' "$wide" | grep -qE '^big +##########== +82% 1234/1500 +- +-$'; then ok "a large task count keeps its cell"; else bad "big row: $(printf '%s\n' "$wide" | grep '^big')"; fi
if [ "$(printf '%s\n' "$wide" | grep -cE '^big ')" = 1 ]; then ok "a project named three times is one row"; else bad "big appears $(printf '%s\n' "$wide" | grep -cE '^big ') times"; fi
if printf '%s\n' "$wide" | grep -qE '^TOTAL  4 projects   plan 1243/1518 tasks'; then ok "and it is counted once in the total (4 projects, 1243/1518)"; else bad "total: $(printf '%s\n' "$wide" | grep '^TOTAL')"; fi
if printf '%s\n' "$wide" | grep -q '^Skipped 1 file that is neither a folder nor a .md map'; then ok "a stray file is skipped and counted"; else bad "stray file"; show "$wide"; fi
if printf '%s\n' "$wide" | grep -qE '^-dash +######====== +50% 3/6'; then ok "a folder whose name starts with a dash is a project"; else bad "dash folder"; show "$wide"; fi

# 9. A map that exists but is malformed is not "no map": it is named in its own note.
mkdir -p "$tmp/w/broken"; cp "$F/bad/PROGRESS.md" "$F/bad/TODO.md" "$tmp/w/broken/"
brk="$(bash "$U" --ascii "$tmp/w/broken" 2>&1)"
if printf '%s\n' "$brk" | grep -q '^A map with format problems, so its numbers may be off: broken ' && ! printf '%s\n' "$brk" | grep -q 'without a map'; then ok "a malformed map is named, not called missing"; else bad "malformed map"; show "$brk"; fi

# 10. --width is applied (and a leading zero is a number, not an error); the default bars are the block characters.
w8="$(bash "$U" --ascii --width 08 "$F/roadmap" 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$w8" | grep -qE '^roadmap +####==== +50% 3/6'; then ok "--width 08 draws 8 cells"; else bad "--width 08 (exit $rc)"; show "$w8"; fi
uni="$(bash "$U" "$F/roadmap" 2>&1)"
if printf '%s\n' "$uni" | grep -q '^roadmap  *██████▒▒▒▒▒▒  *50% 3/6'; then ok "the default output uses the block characters"; else bad "default output"; show "$uni"; fi
want snapshot 5 "$(alone "$F/snapshot" '2 DOCS')" "snapshot: docs as alone"

# 11. It reads only.
before="$(ls -lR "$F" | cksum)"
bash "$U" "$F/sample" "$F/roadmap" > /dev/null 2>&1
if [ "$before" = "$(ls -lR "$F" | cksum)" ]; then ok "the projects are untouched"; else bad "a project changed"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
