#!/usr/bin/env bash
# progress-rollup.sh - the three progress bars of several projects, one row each, and a total line.
# Read-only: it runs progress.sh, which must sit next to this script, twice per project.
# Usage: bash progress-rollup.sh [--ascii] [--width N] <folder or map>...
#        bash progress-rollup.sh ~/Code/*-skills
#
# A target is a project folder (its map is PROGRESS.md in it) or a map, a file named *.md. Any other
# file is skipped, so a glob may hold more than projects; a project named twice is shown once.
# A row: the project (the name of its folder), then for each bar its cells, its percentage done or
# built, and the tasks done (bar 1) or the number of items (bars 2 and 3). A bar the project has
# nothing for prints "-": no plan found, or no map yet.
# The total adds the tasks and the size weights of all projects; it does not average percentages,
# so a large project counts for more than a small one.
#
# --width N  cells per bar (default 12).  --ascii  ASCII bars.
# Exit codes: 0 ok (a folder that is not there is reported in its row), 2 bad usage or no project found.
# Needs bash, awk and sed.
progress_skill_version="0.1.0"

ascii=0; width=12; targets=()
while [ $# -gt 0 ]; do
  case "$1" in
    --version) echo "progress-rollup.sh $progress_skill_version"; exit 0 ;;
    -h|--help) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    --ascii) ascii=1 ;;
    --width) shift; width="${1:-}" ;;
    --) shift; while [ $# -gt 0 ]; do targets+=("$1"); shift; done; break ;;
    -*) echo "progress-rollup.sh: unknown option $1" >&2; exit 2 ;;
    *) targets+=("$1") ;;
  esac
  shift
done
case "$width" in ''|*[!0-9]*) echo "progress-rollup.sh: --width needs a number" >&2; exit 2 ;; esac
width=$((10#$width))
if [ "$width" -lt 8 ] || [ "$width" -gt 80 ]; then echo "progress-rollup.sh: --width must be 8 to 80" >&2; exit 2; fi
if [ "${#targets[@]}" -eq 0 ]; then echo "progress-rollup.sh: name at least one folder or map" >&2; exit 2; fi
here="$(cd "$(dirname "$0")" && pwd)"
R="$here/progress.sh"
if [ ! -f "$R" ]; then echo "progress-rollup.sh: progress.sh must sit next to this script" >&2; exit 2; fi
aflag=""; [ "$ascii" -eq 1 ] && aflag="--ascii"
# A cell: the bar, a space, 4 for the percentage, a space, 9 for the detail ("1234/1500").
gw=$((width + 15))
namecap=32

# The three cells of a row from the text of progress.sh: bar, percentage, detail; "-" for a bar with nothing.
cells() {
  printf '%s\n' "$1" | LC_ALL=C awk -v GW="$gw" '
    function pad(s, w) { while (length(s) < w) s = s " "; return s }
    function cell(bar, pct, det) { return sprintf("%s %4s %-9s", bar, pct, det) }
    /^1 PLAN / { c1 = ($3 ~ /^(no|not|nothing)$/) ? pad("-", GW) : cell($3, $4, $5) }
    /^2 DOCS / { c2 = ($3 ~ /^(no|not|nothing)$/) ? pad("-", GW) : cell($3, $4, $(NF - 1)) }
    /^3 POTENTIAL / { c3 = ($3 ~ /^(no|not|nothing)$/) ? pad("-", GW) : cell($3, $4, $(NF - 1)) }
    END { print c1 "  " c2 "  " c3 }'
}
# The numbers the total needs, from the JSON of progress.sh:
# "<tasks done> <tasks> <docs built weight> <docs weight> <docs items> <potential built weight> <potential weight> <potential items>"
numbers() {
  bash "$R" --json --depth 0 "$1" 2>/dev/null | LC_ALL=C awk '
    # The sum of the numbers in the object "name" of a line, and the value of its first member.
    function obj(line, name,    i, s, n, a, k, b) {
      SUM = 0; FIRST = 0
      i = index(line, "\"" name "\":{"); if (!i) return
      s = substr(line, i + length(name) + 4); sub(/}.*/, "", s)
      n = split(s, a, ",")
      for (k = 1; k <= n; k++) { split(a[k], b, ":"); SUM += b[2]; if (k == 1) FIRST = b[2] + 0 }
    }
    index($0, "{\"id\":1,") { obj($0, "count"); d = FIRST; t = SUM }
    index($0, "{\"id\":2,") && index($0, "\"state\":\"ok\"") { obj($0, "weight"); b2 = FIRST; w2 = SUM; obj($0, "count"); i2 = SUM }
    index($0, "{\"id\":3,") && index($0, "\"state\":\"ok\"") { obj($0, "weight"); b3 = FIRST; w3 = SUM; obj($0, "count"); i3 = SUM }
    END { print d + 0, t + 0, b2 + 0, w2 + 0, i2 + 0, b3 + 0, w3 + 0, i3 + 0 }'
}
# chars: the number of characters of a name. namecol: the name cut to the cap and followed by the
# spaces that fill its column. Neither bash ${#name} nor printf %-Ns can be trusted for this: one
# counts characters or bytes depending on the locale, the other always pads bytes.
# Characters are counted by awk in the C locale as the bytes that do not continue a UTF-8 character,
# so the result does not depend on the locale this shell happens to run in.
chars() {
  printf '%s\n' "$1" | LC_ALL=C awk '
    BEGIN { for (i = 128; i <= 191; i++) CONT = CONT sprintf("%c", i) }
    NR == 1 { n = 0; len = length($0); for (i = 1; i <= len; i++) if (index(CONT, substr($0, i, 1)) == 0) n++; print n }'
}
namecol() {
  printf '%s\n' "$1" | LC_ALL=C awk -v W="$namew" -v CAP="$namecap" '
    BEGIN { for (i = 128; i <= 191; i++) CONT = CONT sprintf("%c", i) }
    NR == 1 {
      s = $0; len = length(s); n = 0
      for (i = 1; i <= len; i++) if (index(CONT, substr(s, i, 1)) == 0) n++
      if (n > CAP) {
        o = ""; n = 0
        for (i = 1; i <= len; i++) { ch = substr(s, i, 1); if (index(CONT, ch) == 0) { if (n == CAP - 1) break; n++ } o = o ch }
        s = o "~"; n = CAP
      }
      printf "%s", s
      for (i = n; i < W; i++) printf " "
    }'
}

# Resolve each target to a name and a map. A target that starts with "-" is a path, not an option.
names=(); maps=(); namew=7; seen=$'\n'; skipped=0
for t in "${targets[@]}"; do
  case "$t" in -*) t="./$t" ;; esac
  if [ -d "$t" ]; then
    folder="$(cd "$t" && pwd)"; map="$folder/PROGRESS.md"
  elif [ -f "$t" ]; then
    case "$t" in *.md|*.MD) ;; *) skipped=$((skipped + 1)); continue ;; esac
    folder="$(cd "$(dirname "$t")" && pwd)"; map="$folder/$(basename "$t")"
  else
    name="$(basename "$t")"
    names+=("$name"); maps+=("")
    nlen="$(chars "$name")"; [ "$nlen" -gt "$namew" ] && namew="$nlen"
    continue
  fi
  case "$seen" in *$'\n'"$map"$'\n'*) continue ;; esac
  seen="$seen$map"$'\n'
  name="$(basename "$folder")"
  names+=("$name"); maps+=("$map")
  nlen="$(chars "$name")"; [ "$nlen" -gt "$namew" ] && namew="$nlen"
done
[ "$namew" -gt "$namecap" ] && namew="$namecap"

rowsout=""; found=0; nomap=0; broken=""
td=0; tt=0; tb2=0; tw2=0; ti2=0; tb3=0; tw3=0; ti3=0
i=0
while [ "$i" -lt "${#names[@]}" ]; do
  name="${names[$i]}"; map="${maps[$i]}"; i=$((i + 1))
  if [ -z "$map" ]; then
    rowsout="$rowsout$(namecol "$name")  (not found)"$'\n'
    continue
  fi
  found=$((found + 1))
  text="$(bash "$R" --depth 0 --width "$width" $aflag "$map" 2>/dev/null)"
  rowsout="$rowsout$(printf '%s  %s' "$(namecol "$name")" "$(cells "$text")" | sed 's/[[:space:]]*$//')"$'\n'
  # No map is a missing or empty file; a map the renderer calls malformed is named in a note.
  if [ ! -s "$map" ]; then nomap=$((nomap + 1)); fi
  case "$text" in *"format problem"*) broken="${broken:+$broken, }$name" ;; esac
  read -r d t b2 w2 i2 b3 w3 i3 <<< "$(numbers "$map")"
  td=$((td + d)); tt=$((tt + t)); tb2=$((tb2 + b2)); tw2=$((tw2 + w2)); ti2=$((ti2 + i2)); tb3=$((tb3 + b3)); tw3=$((tw3 + w3)); ti3=$((ti3 + i3))
done
if [ "$found" -eq 0 ]; then echo "progress-rollup.sh: none of the targets is a project folder or a map" >&2; exit 2; fi

plural() { if [ "$1" -eq 1 ]; then echo "$1 $2"; else echo "$1 $3"; fi; }
pct() { echo $(( ($1 * 100 + $2 / 2) / $2 )); }
printf 'PROGRESS ROLL-UP  (%s)\n\n' "$(plural "$found" project projects)"
printf '%s  %s  %s  %s\n' "$(namecol project)" "$(printf "%-${gw}s" "1 PLAN")" "$(printf "%-${gw}s" "2 DOCS")" "3 POTENTIAL"
printf '%s' "$rowsout"
total="TOTAL  $(plural "$found" project projects)"
if [ "$tt" -gt 0 ]; then total="$total   plan $td/$tt tasks ($(pct "$td" "$tt")%)"; else total="$total   plan -"; fi
if [ "$tw2" -gt 0 ]; then total="$total   docs $(pct "$tb2" "$tw2")% built of $ti2 items"; else total="$total   docs -"; fi
if [ "$tw3" -gt 0 ]; then total="$total   potential $(pct "$tb3" "$tw3")% built of $ti3 items"; else total="$total   potential -"; fi
echo
echo "$total"
if [ "$nomap" -gt 0 ]; then
  echo "$nomap of $(plural "$found" project projects) without a map: only the plan is counted there, by the default rules (checkboxes of"
  echo "TODO.md and ROADMAP.md). Run /progress in a project to map it and to read a plan that is not a checkbox list."
fi
if [ -n "$broken" ]; then echo "A map with format problems, so its numbers may be off: $broken (run progress.sh --check there)."; fi
if [ "$skipped" -gt 0 ]; then echo "Skipped $(plural "$skipped" file files) that is neither a folder nor a .md map."; fi
echo
if [ "$ascii" -eq 1 ]; then echo "# done or built   = planned   - documented, not planned   . prospect, not documented"
else echo "█ done or built   ▒ planned   ░ documented, not planned   · prospect, not documented"; fi
echo "Each bar: percentage done or built, then tasks done (plan) or the number of items (docs, potential)."
echo "The total adds tasks and size weights across the projects; it does not average their percentages."
exit 0
