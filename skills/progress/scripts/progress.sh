#!/usr/bin/env bash
# progress.sh - render the three progress bars of the progress skill. Read-only: it never writes a file.
# Usage: bash progress.sh [--check [--strict]] [--ascii] [--items] [--json | --html | --line] [--depth N] [--width N] [PROGRESS.md]
#
#   1 PLAN       counted from the plan sources named on the map's "Plan:" line (checkbox Markdown, and the
#                [Unreleased] section of a changelog) and from the map's own optional "## Plan" section.
#                Unit: a leaf task (a checkbox without checkbox children).
#   2 DOCS       the "Documented" section of the map: built / planned / documented but not planned.
#   3 POTENTIAL  Documented plus Prospects: built / planned / documented / not documented yet.
#                Bars 2 and 3 are weighted by size: S 1, M 2, L 3, XL 5 (no size counts as M).
#
# Without a "Plan:" line the sources are TODO.md and ROADMAP.md, plus CHANGELOG.md when TODO.md is a
# todo-skills backlog ("# Active Backlog"). Paths are relative to the folder of the map.
# --check prints "FAIL C<n>: ..." and "WARN W<n>: ..." lines for the map instead of the bars.
# --strict   with --check: a WARN fails the run like a FAIL (exit 1). Without --check it does nothing.
# --depth N  levels of sub-sections under each bar (default 2, 0 for the three bars alone).
# --items    under each sub-section, list the tasks and capabilities it counts: the cell character of the
#            stage, the ID and the title. Bar 3 lists only the prospects, since bar 2 lists the rest.
# --json     instead of the text, one JSON document: per bar and per sub-section the counts, the
#            weights (bars 2 and 3) and the percentages the text prints. --depth applies.
# --html     instead of the text, a self-contained HTML page on stdout (no script, nothing loaded): the
#            three bars, a collapsible row per sub-section and the items behind it, light and dark.
#            Redirect it to a file: bash progress.sh --html > docs/progress.html
# --line     instead of the text, one line for a prompt or a status line: the project, then per bar
#            its cells (8 unless --width says otherwise) and the percentage done or built.
# Exit codes: 0 ok, 1 --check found a FAIL (with --strict: or a WARN), 2 bad usage or awk could not run.
# Needs only bash, awk, grep, sed and tr.
progress_skill_version="0.1.0"

check=0; ascii=0; depth=2; width=""; items=0; json=0; strict=0; html=0; line=0; ledger=""
while [ $# -gt 0 ]; do
  case "$1" in
    --version) echo "progress.sh $progress_skill_version"; exit 0 ;;
    -h|--help) sed -n '2,27p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    --check) check=1 ;;
    --ascii) ascii=1 ;;
    --items) items=1 ;;
    --json) json=1 ;;
    --strict) strict=1 ;;
    --html) html=1 ;;
    --line) line=1 ;;
    --depth) shift; depth="${1:-}" ;;
    --width) shift; width="${1:-missing}" ;;
    -*) echo "progress.sh: unknown option $1" >&2; exit 2 ;;
    *) ledger="$1" ;;
  esac
  shift
done
# Without --width a bar has 24 cells, and 8 on the one line of --line.
if [ -z "$width" ]; then if [ "$line" -eq 1 ]; then width=8; else width=24; fi; fi
case "$depth" in ''|*[!0-9]*) echo "progress.sh: --depth needs a number" >&2; exit 2 ;; esac
case "$width" in ''|*[!0-9]*) echo "progress.sh: --width needs a number" >&2; exit 2 ;; esac
# Base 10 whatever the leading zeros: "08" is eight, not a broken octal number.
depth=$((10#$depth)); width=$((10#$width))
if [ "$width" -lt 8 ] || [ "$width" -gt 80 ]; then echo "progress.sh: --width must be 8 to 80" >&2; exit 2; fi
if [ $((json + html + line)) -gt 1 ]; then echo "progress.sh: --json, --html and --line cannot be combined" >&2; exit 2; fi

ledger="${ledger:-PROGRESS.md}"
root="$(dirname "$ledger")"
project="$(basename "$(cd "$root" 2>/dev/null && pwd || printf '%s' "$root")")"

# Plan sources: the "Plan:" line above the first "## " heading of the map, else the defaults.
srcs=()
named=0
if [ -f "$ledger" ]; then
  plan_line="$(sed -n '/^## /q;p' "$ledger" | tr -d '\r' | grep -m1 -E '^([-*] )?Plan:' | sed -e 's/^[-*] //' -e 's/^Plan:[[:space:]]*//' -e 's/`//g')"
  if [ -n "$plan_line" ]; then
    named=1
    case "$plan_line" in none|None|NONE|-) plan_line="" ;; esac
    IFS="," read -ra parts <<< "$plan_line"
    for p in "${parts[@]}"; do
      p="$(printf '%s' "$p" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
      [ -n "$p" ] && srcs+=("$p")
    done
  fi
fi
if [ "$named" -eq 0 ]; then
  srcs=(TODO.md ROADMAP.md)
  if [ -f "$root/TODO.md" ] && head -n 5 "$root/TODO.md" | grep -q '^# Active Backlog'; then srcs+=(CHANGELOG.md); fi
fi

args=()
missing=""
looked=""
nsrc=0
for s in "${srcs[@]}"; do
  looked="${looked:+$looked, }$s"
  if [ ! -f "$root/$s" ]; then
    [ "$named" -eq 1 ] && missing="${missing:+$missing, }$s"
    continue
  fi
  case "$(basename "$s" | tr '[:upper:]' '[:lower:]')" in
    changelog*|history*|changes*) args+=("kind=changelog") ;;
    *) args+=("kind=plan") ;;
  esac
  args+=("$root/$s")
  nsrc=$((nsrc + 1))
done
if [ -f "$ledger" ]; then args+=("kind=ledger" "$ledger"); fi
if [ ${#args[@]} -eq 0 ]; then args=(/dev/null); fi

if [ "$ascii" -eq 1 ]; then g1='#'; g2='='; g3='-'; g4='.'; ell='~'
else g1='█'; g2='▒'; g3='░'; g4='·'; ell='…'; fi

# Free text reaches awk through the environment: -v would read a backslash in a Windows path as an escape.
out="$(LC_ALL=C P_PROJECT="$project" P_LOOKED="$looked" P_LEDGER="$ledger" \
  awk -v G1="$g1" -v G2="$g2" -v G3="$g3" -v G4="$g4" -v ELL="$ell" -v MID='·' \
  -v CHECK="$check" -v DEPTH="$depth" -v WIDTH="$width" -v ITEMS="$items" -v JSON="$json" -v HTML="$html" -v LINE="$line" -v NSRC="$nsrc" '
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function rep(s, n,    r) { r = ""; while (n-- > 0) r = r s; return r }
# Display length: bytes that are not UTF-8 continuation bytes (awk runs in the C locale).
function dlen(s,    i, n, len) { n = 0; len = length(s); for (i = 1; i <= len; i++) if (index(CONT, substr(s, i, 1)) == 0) n++; return n }
function cut(s, w,    i, n, len, ch, o) {
  if (dlen(s) <= w) return s
  n = 0; o = ""; len = length(s)
  for (i = 1; i <= len; i++) {
    ch = substr(s, i, 1)
    if (index(CONT, ch) == 0) { if (n == w - 1) break; n++ }
    o = o ch
  }
  return o ELL
}
function pad(s, w) { return s rep(" ", w - dlen(s)) }
# Heading text without leading emoji or symbols.
function clean(h,    ch, o) {
  o = trim(h)
  while (o != "") {
    ch = substr(o, 1, 1)
    if (ch == LEAD4) o = substr(o, 5)
    else if (ch == LEADE2 || substr(o, 1, 3) == VS16) o = substr(o, 4)
    else if (ch == " " || ch == "\t") o = substr(o, 2)
    else break
  }
  return (o == "" ? trim(h) : o)
}
function base(p) { sub(/^.*[\/\\]/, "", p); return p }
function fail(code, text) { msg[++nmsg] = "FAIL " code ": " text; fails++ }
function warn(code, text) { msg[++nmsg] = "WARN " code ": " text }
function bump(b, key, stage, w) { WT_[b, key, stage] += w; N_[b, key, stage]++ }
# Add one item to bar b: to the bar itself and to every sub-section on its path, down to DEPTH.
function add(b, path, stage, w,    n, a, i, key, parent) {
  bump(b, "", stage, w)
  n = split(path, a, SEP)
  key = ""
  for (i = 1; i <= n && i <= DEPTH; i++) {
    parent = key
    key = (i == 1 ? a[i] : key SEP a[i])
    if (!((b, key) in seen)) { seen[b, key] = 1; kids[b, parent, ++nk[b, parent]] = key }
    bump(b, key, stage, w)
  }
  LASTKEY = key
}
function field(det, key,    i, v, j, tag) {
  tag = " " MID " " key ":"
  i = index(det, tag)
  if (!i) return ""
  v = substr(det, i + length(tag))
  j = index(v, " " MID " ")
  if (j) v = substr(v, 1, j - 1)
  return trim(v)
}
function emitpaths(id, val,    n, a, k, p) {
  n = split(val, a, /,[ \t]*/)
  for (k = 1; k <= n; k++) {
    p = trim(a[k]); gsub(/`/, "", p)
    if (p == "" || p ~ /:\/\// || p ~ /[ \t]/) continue
    sub(/#.*$/, "", p); sub(/:[0-9]+(-[0-9]+)?$/, "", p)
    if (p != "") print "@PATH\t" id "\t" p
  }
}
# With --items: one line under the sub-section that add() just counted an item into. The text is cut
# before the suffix, so a long title keeps its "(blocked)" or "(3 tasks)".
function additem(b, gi, text, suffix, word,    n) {
  if (!ITEMS && !HTML) return
  if (text == "") text = "(untitled)"
  n = ++nit[b, LASTKEY]; it[b, LASTKEY, n] = G[gi] " " cut(text, 100) suffix
  # For the page: the stage as a number and in words, and the text uncut.
  itg[b, LASTKEY, n] = gi; itt[b, LASTKEY, n] = text; itw[b, LASTKEY, n] = word
}
# The ID and the title of a changelog entry, for its item line: the text before the fields a
# todo-skills entry ends with (Ref, Validated, From, Docs, Includes), without a "(type):" tag.
function entrylabel(s,    id, j, k, key, nkeys, keys) {
  sub(/^[-*+] +/, "", s); id = ""
  if (match(s, /^\*\*[^*]+\*\*/)) {
    id = substr(s, 3, RLENGTH - 4); s = substr(s, RLENGTH + 1)
    sub(/^ *\([^)]*\)/, "", s); sub(/^ *: */, "", s)
  }
  nkeys = split("Ref:|Validated:|From:|Docs:|Includes:", keys, "|")
  for (k = 1; k <= nkeys; k++) {
    j = index(s, ". " keys[k]); if (j) s = substr(s, 1, j - 1)
    j = index(s, "; " keys[k]); if (j) s = substr(s, 1, j - 1)
  }
  s = trim(s); sub(/\.$/, "", s)
  return trim((id != "" ? id " " : "") s)
}
# One changelog entry: remember its IDs as finished; in [Unreleased] it also counts as shipped work.
function flushentry(    s, inc, i, j, n, ids, k, m, isparent, leaves) {
  if (entry == "") return
  s = entry; entry = ""; n = 0
  if (match(s, /^[-*+] \*\*[A-Z]+-[0-9]+(\.[0-9]+)*\*\*/)) { k = substr(s, 5, RLENGTH - 6); pid[k] = 1; piddone[k] = 1 }
  i = index(s, "Includes:")
  if (i) {
    inc = substr(s, i + 9)
    j = index(inc, ". "); if (j) inc = substr(inc, 1, j - 1)
    j = index(inc, ";"); if (j) inc = substr(inc, 1, j - 1)
    while (match(inc, /[A-Z]+-[0-9]+(\.[0-9]+)*/)) { ids[++n] = substr(inc, RSTART, RLENGTH); inc = substr(inc, RSTART + RLENGTH) }
    for (k = 1; k <= n; k++) { pid[ids[k]] = 1; piddone[ids[k]] = 1 }
  }
  if (!eun) return
  leaves = 0
  for (k = 1; k <= n; k++) {
    isparent = 0
    for (m = 1; m <= n; m++) if (m != k && index(ids[m], ids[k] ".") == 1) isparent = 1
    if (!isparent) leaves++
  }
  if (n == 0) leaves = 1
  shipped += leaves
  shiplabel[++nship] = entrylabel(s); shipleaves[nship] = leaves
}
# One line of a plan source, or of the "## Plan" section of the map: a checkbox is a task, nested by indentation.
# (No apostrophes anywhere in this awk program: it sits inside single quotes.)
function planline(    ws, ind, mk, rest, t, id, n, x) {
  match(line, /^[ \t]*/); ws = substr(line, 1, RLENGTH)
  ind = length(ws); ind += 3 * gsub(/\t/, "", ws)
  if (match(line, /^[ \t]*[-*+] \[.\] /)) {
    mk = substr(line, RLENGTH - 2, 1)
    rest = substr(line, RLENGTH + 1)
    t = ++nt
    tind[t] = ind; tmk[t] = mk; thead[t] = heading; ttodo[t] = todofmt; tsrc[t] = (kind == "ledger" ? "plan" : FILENAME)
    id = ""
    if (match(rest, /^\*\*[^*]+\*\*/)) { id = substr(rest, 3, RLENGTH - 4); rest = substr(rest, RLENGTH + 1) }
    # The title is what follows the header fields of a todo-skills task (priority, complexity, size).
    n = split(rest, f, " " MID " "); x = 1
    while (x < n && (trim(f[x]) == "" || trim(f[x]) ~ /^(P[0-9]|low|mid|high|S|M|L|XL)$/)) x++
    rest = f[x]
    for (x++; x <= n; x++) rest = rest " " MID " " f[x]
    tlabel[t] = (id != "" ? id " " : "") trim(rest)
    while (sp > 0 && tind[stk[sp]] >= ind) sp--
    tpar[t] = (sp > 0 ? stk[sp] : 0)
    if (tpar[t]) tkids[tpar[t]]++
    stk[++sp] = t
    if (id != "") { pid[id] = 1; if (mk == "x" || mk == "X") piddone[id] = 1 }
    return
  }
  if (sp > 0 && match(line, /Lane:[ \t]*/)) {
    x = substr(line, RSTART + RLENGTH); sub(/[ \t].*$/, "", x)
    if (x != "") tlane[stk[sp]] = x
  }
}
function alloc(n, cells, minone,    i, sum, used, bi, bf, k) {
  sum = 0
  for (i = 1; i <= n; i++) { sum += v[i]; c[i] = 0 }
  if (sum <= 0) return 0
  used = 0
  for (i = 1; i <= n; i++) { q[i] = v[i] * cells / sum; c[i] = int(q[i] + 0.0000001); fr[i] = q[i] - c[i]; used += c[i] }
  while (used < cells) {
    bi = 0; bf = -2
    # Largest remainder first; on a tie the earlier stage, whatever the floating point noise says.
    for (i = 1; i <= n; i++) if (fr[i] > bf + 0.000001) { bf = fr[i]; bi = i }
    c[bi]++; fr[bi] = -1; used++
  }
  if (minone) for (i = 1; i <= n; i++) if (v[i] > 0 && c[i] == 0) {
    bi = 0
    for (k = 1; k <= n; k++) if (c[k] > 1 && (bi == 0 || c[k] > c[bi])) bi = k
    if (bi) { c[bi]--; c[i] = 1 }
  }
  return sum
}
function setv(b, key) {
  if (b == 1) { v[1] = WT_[b, key, "done"] + 0; v[2] = WT_[b, key, "active"] + WT_[b, key, "blocked"] + WT_[b, key, "open"]; return 2 }
  v[1] = WT_[b, key, "built"] + 0; v[2] = WT_[b, key, "planned"] + 0; v[3] = WT_[b, key, "doc"] + 0
  if (b == 2) return 3
  v[4] = WT_[b, key, "idea"] + 0
  return 4
}
function barstr(b, key,    n, i, s) {
  n = setv(b, key)
  if (alloc(n, WIDTH, 1) <= 0) return rep(" ", WIDTH)
  s = ""
  for (i = 1; i <= n; i++) s = s rep(G[i], c[i])
  return s
}
function cnt(b, key, stage) { return N_[b, key, stage] + 0 }
function plural(n, one, many) { return n " " (n == 1 ? one : many) }
function rowtext(b, key, isroot,    n, i, t, done, total, built, items) {
  n = setv(b, key)
  if (alloc(n, 100, 1) <= 0) return "nothing here yet"
  for (i = 1; i <= 4; i++) pc[i] = c[i]
  if (b == 1) {
    done = cnt(b, key, "done"); total = done + cnt(b, key, "active") + cnt(b, key, "blocked") + cnt(b, key, "open")
    t = sprintf("%3d%%  %d/%d", pc[1], done, total) (isroot ? " tasks done" : "")
    if (cnt(b, key, "active")) t = t " " MID " " cnt(b, key, "active") " active"
    if (cnt(b, key, "blocked")) t = t " " MID " " cnt(b, key, "blocked") " blocked"
    if (isroot && done == total) t = t " " MID " nothing open"
    return t
  }
  # Percentages are weighted by size, so item counts are shown as plain numbers, never as a fraction beside them.
  built = cnt(b, key, "built")
  items = built + cnt(b, key, "planned") + cnt(b, key, "doc") + (b == 3 ? cnt(b, key, "idea") : 0)
  if (isroot && b == 2)
    return sprintf("%3d%% built %s %d%% planned %s %d%% not planned %s %s", pc[1], MID, pc[2], MID, pc[3], MID, plural(items, "item", "items"))
  if (isroot)
    return sprintf("%3d%% built %s %d%% planned %s %d%% not planned %s %d%% not documented %s %s", pc[1], MID, pc[2], MID, pc[3], MID, pc[4], MID, plural(items, "item", "items"))
  t = sprintf("%3d%%  %d built", pc[1], built)
  if (cnt(b, key, "planned")) t = t " " MID " " cnt(b, key, "planned") " planned"
  if (cnt(b, key, "doc")) t = t " " MID " " cnt(b, key, "doc") " not planned"
  if (b == 3 && cnt(b, key, "idea")) t = t " " MID " " plural(cnt(b, key, "idea"), "prospect", "prospects")
  return t
}
# --json: a JSON string. Built character by character, since the backslash rules of gsub differ between awks.
function jstr(s,    i, n, ch, o) {
  o = ""; n = length(s)
  for (i = 1; i <= n; i++) {
    ch = substr(s, i, 1)
    if (ch == "\\") o = o "\\\\"
    else if (ch == "\"") o = o "\\\""
    else if (ch < " ") o = o " "
    else o = o ch
  }
  return "\"" o "\""
}
# --json: the counts, weights and percentages of one bar or sub-section, as the members of an object.
function jnums(b, key,    n, s) {
  n = setv(b, key)
  alloc(n, 100, 1)
  if (b == 1)
    return "\"count\":{\"done\":" cnt(b, key, "done") ",\"active\":" cnt(b, key, "active") ",\"blocked\":" cnt(b, key, "blocked") ",\"open\":" cnt(b, key, "open") "},\"percent\":{\"done\":" (c[1] + 0) ",\"not_done\":" (c[2] + 0) "}"
  s = "\"count\":{\"built\":" cnt(b, key, "built") ",\"planned\":" cnt(b, key, "planned") ",\"not_planned\":" cnt(b, key, "doc") (b == 3 ? ",\"not_documented\":" cnt(b, key, "idea") : "") "}"
  s = s ",\"weight\":{\"built\":" (v[1] + 0) ",\"planned\":" (v[2] + 0) ",\"not_planned\":" (v[3] + 0) (b == 3 ? ",\"not_documented\":" (v[4] + 0) : "") "}"
  s = s ",\"percent\":{\"built\":" (c[1] + 0) ",\"planned\":" (c[2] + 0) ",\"not_planned\":" (c[3] + 0) (b == 3 ? ",\"not_documented\":" (c[4] + 0) : "") "}"
  return s
}
# --json: one line per sub-section of bar b, in tree order, into jline[1..nj].
function jsections(b, key,    i, n, a, m, p, k) {
  if (key != "") {
    m = split(key, a, SEP); p = ""
    for (k = 1; k <= m; k++) p = p (k > 1 ? "," : "") jstr(a[k])
    jline[++nj] = "{\"path\":[" p "]," jnums(b, key) "}"
  }
  n = nk[b, key]
  for (i = 1; i <= n; i++) jsections(b, kids[b, key, i])
}
# --html: text made safe for element content and attribute values.
function hesc(s,    i, n, ch, o) {
  o = ""; n = length(s)
  for (i = 1; i <= n; i++) {
    ch = substr(s, i, 1)
    if (ch == "&") o = o "&amp;"
    else if (ch == "<") o = o "&lt;"
    else if (ch == ">") o = o "&gt;"
    else if (ch == "\"") o = o "&quot;"
    else if (ch < " ") o = o " "
    else o = o ch
  }
  return o
}
# --html: the segmented bar of one bar or sub-section. Segments grow by weight; an empty stage draws
# nothing; the percentages are in the label for a screen reader and in a tooltip on each segment.
function htrack(b, key, tag, label,    n, i, s, aria) {
  n = setv(b, key)
  alloc(n, 100, 1)
  aria = ""; s = ""
  for (i = 1; i <= n; i++) {
    aria = aria (i > 1 ? ", " : "") c[i] "% " hstage[b, i]
    if (v[i] > 0) s = s "<span class=\"s" i "\" style=\"flex-grow:" v[i] "\" title=\"" hstage[b, i] ": " c[i] "%\"></span>"
  }
  return "<" tag " class=\"track\" role=\"img\" aria-label=\"" hesc(label) ": " aria "\">" s "</" tag ">"
}
# --html: the numbers of a row, as the text row prints them.
function hnums(b, key, isroot,    t) {
  t = rowtext(b, key, isroot)
  gsub(/  +/, " ", t); t = trim(t)
  # The text sets the leading percentage apart with two spaces; the page does it with a dot.
  if (match(t, /^[0-9]+% [0-9]/)) t = substr(t, 1, RLENGTH - 2) " " MID " " substr(t, RLENGTH)
  return "<span class=\"nums\">" hesc(t) "</span>"
}
function hitems(b, key,    j, n) {
  n = nit[b, key] + 0
  if (n == 0) return
  print "<ul class=\"items\">"
  for (j = 1; j <= n; j++)
    print "<li><i class=\"s" itg[b, key, j] "\"></i><span class=\"t\">" hesc(itt[b, key, j]) "</span> <span class=\"st\">" hesc(itw[b, key, j]) "</span></li>"
  print "</ul>"
}
# --html: one collapsible row per sub-section, its own items first, then the nested sub-sections.
function hsection(b, key,    i, n, a, m, k, path, track) {
  m = split(key, a, SEP)
  path = jname[b]
  for (k = 1; k <= m; k++) path = path "/" a[k]
  track = htrack(b, key, "span", a[m])
  # "+ 0": an unset array element compared with 0 is a string comparison in busybox awk.
  n = nk[b, key] + 0
  # A row with nothing behind it (in bar 3: a sub-section without prospects) does not pretend to open.
  if (n == 0 && nit[b, key] + 0 == 0) {
    print "<div class=\"sec\" data-path=\"" hesc(path) "\"><p class=\"srow\"><span class=\"name leaf\">" hesc(a[m]) "</span>" track hnums(b, key, 0) "</p></div>"
    return
  }
  print "<details class=\"sec\" data-path=\"" hesc(path) "\"><summary><span class=\"name\">" hesc(a[m]) "</span>" track hnums(b, key, 0) "</summary>"
  hitems(b, key)
  for (i = 1; i <= n; i++) hsection(b, kids[b, key, i])
  print "</details>"
}
function build(b, key, level,    i, n, a, m) {
  if (key != "") {
    m = split(key, a, SEP)
    nrow++; rb[nrow] = b; rk[nrow] = key; rroot[nrow] = 0; rlev[nrow] = level
    rlab[nrow] = rep("  ", level) cut(a[m], 24)
  }
  n = nk[b, key]
  for (i = 1; i <= n; i++) build(b, kids[b, key, i], level + 1)
}
BEGIN {
  SEP = "\035"
  for (i = 128; i <= 191; i++) CONT = CONT sprintf("%c", i)
  LEAD4 = sprintf("%c", 240); LEADE2 = sprintf("%c", 226); VS16 = sprintf("%c%c%c", 239, 184, 143)
  SZ["S"] = 1; SZ["M"] = 2; SZ["L"] = 3; SZ["XL"] = 5
  G[1] = G1; G[2] = G2; G[3] = G3; G[4] = G4
  PROJECT = ENVIRON["P_PROJECT"]; LOOKED = ENVIRON["P_LOOKED"]; LEDGER = ENVIRON["P_LEDGER"]
}
{
  line = $0; sub(/\r$/, "", line)
  if (FNR == 1) { flushentry(); fence = 0; sp = 0; heading = ""; todofmt = 0; inun = 0; cur = 0; sec = ""; nstack = 0 }
  if (line ~ /^[ \t]*(```|~~~)/) { fence = !fence; next }
  if (fence) next
}
kind == "plan" {
  if (line ~ /^#+[ \t]/) {
    sp = 0
    if (line ~ /^#[ \t]/) { if (line ~ /Active Backlog/) todofmt = 1 }
    else { h = line; sub(/^#+[ \t]+/, "", h); heading = clean(h) }
    next
  }
  planline()
  next
}
kind == "changelog" {
  if (line ~ /^##[ \t]/) { flushentry(); inun = (tolower(line) ~ /unreleased/) ? 1 : 0; next }
  if (line ~ /^#/) { flushentry(); next }
  if (line ~ /^[-*+] /) { flushentry(); entry = line; eun = inun; next }
  if (entry != "") entry = entry " " trim(line)
  next
}
kind == "ledger" {
  hasledger = 1
  if (line ~ /^#/) {
    match(line, /^#+/); lv = RLENGTH
    h = line; sub(/^#+[ \t]*/, "", h)
    cur = 0
    if (lv == 2) {
      low = tolower(h); nstack = 0
      if (low ~ /documented/) { sec = "doc"; hasdoc = 1 }
      else if (low ~ /prospect/) { sec = "idea"; hasidea = 1 }
      else if (low ~ /plan/) { sec = "plan"; heading = ""; sp = 0 }
      else sec = ""
    } else if (lv > 2 && sec == "plan") { heading = clean(h); sp = 0 }
    else if (lv > 2 && sec != "") {
      d = lv - 2; if (d > nstack + 1) d = nstack + 1
      area[d] = clean(h); nstack = d
    }
    next
  }
  if (sec == "") {
    if (match(line, /Updated:[ \t]*/)) { updated = trim(substr(line, RSTART + RLENGTH)); gsub(/`/, "", updated) }
    next
  }
  if (sec == "plan") { planline(); next }
  if (match(line, /^[-*+] \[.\] /)) {
    mk = substr(line, RLENGTH - 2, 1); rest = substr(line, RLENGTH + 1)
    cur = ++ni; imk[cur] = mk; isec[cur] = sec; iln[cur] = FNR; idet[cur] = ""
    id = ""
    if (match(rest, /^\*\*[^*]+\*\*/)) { id = substr(rest, 3, RLENGTH - 4); rest = substr(rest, RLENGTH + 1) }
    iid[cur] = id
    sub("^ *" MID " *", "", rest)
    n = split(rest, f, " " MID " ")
    k = 1; isz[cur] = ""
    if (n > 1 && (f[1] in SZ)) { isz[cur] = f[1]; k = 2 }
    title = f[k]
    for (k++; k <= n; k++) title = title " " MID " " f[k]
    ititle[cur] = trim(title)
    p = ""
    for (d = 1; d <= nstack; d++) p = (d == 1 ? area[d] : p SEP area[d])
    ipath[cur] = (p == "" ? "General" : p)
    next
  }
  if (cur && line ~ /^[ \t]+[^ \t]/) { x = trim(line); sub(/^[-*+] +/, "", x); idet[cur] = idet[cur] " " MID " " x }
  next
}
END {
  flushentry()
  # Bar 1: the leaves of the plan sources, then the work already shipped in [Unreleased].
  for (t = 1; t <= nt; t++) {
    if (tkids[t] > 0) continue
    skip = 0; r = t; chain = ""
    for (a = t; a; a = tpar[a]) {
      if (tmk[a] == "-") skip = 1
      if (a != t) chain = tlabel[a] (chain == "" ? "" : SEP chain)
      r = a
    }
    if (skip) continue
    if (tlane[r] != "") g = tlane[r]
    else if (ttodo[t]) g = "main"
    else if (thead[r] != "") g = thead[r]
    else g = base(tsrc[t])
    mk = tmk[t]
    st = (mk == "x" || mk == "X") ? "done" : (mk == "/" ? "active" : (mk == "!" ? "blocked" : "open"))
    add(1, g (chain == "" ? "" : SEP chain), st, 1); nleaf++
    additem(1, (st == "done" ? 1 : 2), tlabel[t], (st == "active" ? " (active)" : (st == "blocked" ? " (blocked)" : "")), st)
  }
  for (e = 1; e <= nship; e++) {
    for (k = 1; k <= shipleaves[e]; k++) add(1, "shipped (unreleased)", "done", 1)
    additem(1, 1, shiplabel[e], (shipleaves[e] > 1 ? " (" shipleaves[e] " tasks)" : ""), "done" (shipleaves[e] > 1 ? ", " shipleaves[e] " tasks" : ""))
  }

  # Bars 2 and 3: the capability map.
  if (hasledger && !hasdoc) fail("C7", "no \"## Documented\" section")
  if (hasledger && !hasidea) fail("C7", "no \"## Prospects\" section")
  for (i = 1; i <= ni; i++) {
    mk = imk[i]; id = iid[i]
    name = (id != "" ? id : "line " iln[i])
    if (id == "") fail("C1", "line " iln[i] ": item has no **ID**")
    else if (id in idline) fail("C1", id ": duplicate ID (lines " idline[id] " and " iln[i] ")")
    else idline[id] = iln[i]
    if (id != "" && id !~ /^(DOC|IDEA)-[0-9][0-9][0-9]+$/) fail("C1", id ": an ID is DOC-NNN or IDEA-NNN, three digits or more")
    if (ititle[i] == "") fail("C1", name ": item has no title")
    nchecked++
    if (mk == "-") continue
    if (mk == "x" || mk == "X") st = "built"
    else if (mk == ">") st = "planned"
    else if (mk == " ") st = (isec[i] == "doc" ? "doc" : "idea")
    else if (mk == "?" && isec[i] == "idea") st = "idea"
    else if (mk == "?") { fail("C2", name ": [?] belongs under Prospects; a documented item without a plan is [ ]"); st = "doc" }
    else { fail("C2", name ": unknown marker [" mk "] (use x, >, space, ? or -)"); continue }
    w = (isz[i] != "" ? SZ[isz[i]] : 2)
    det = idet[i] " " MID " "
    src = field(det, "Source"); ev = field(det, "Evidence"); pl = field(det, "Plan"); why = field(det, "Why")
    if (isec[i] == "doc" && src == "") fail("C3", name ": a documented item needs Source:")
    if (st == "built" && ev == "") fail("C4", name ": a built item needs Evidence:")
    if (st == "planned" && pl == "") fail("C5", name ": a planned item needs Plan:")
    if (st == "idea" && why == "") fail("C6", name ": a prospect needs Why:")
    if (CHECK) { emitpaths(name, src); emitpaths(name, ev) }
    if (st == "planned" && pl != "" && (NSRC > 0 || nt > 0)) {
      s = pl; nid = 0; ndone = 0
      while (match(s, /[A-Z]+-[0-9]+(\.[0-9]+)*/)) {
        x = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH); nid++
        if (!(x in pid)) warn("W2", name ": Plan: " x " is not in the plan sources")
        else if (x in piddone) ndone++
      }
      if (nid > 0 && ndone == nid) warn("W3", name ": every plan item it names is finished (" pl "); verify and mark it [x]")
    }
    gi = (st == "built" ? 1 : (st == "planned" ? 2 : (st == "doc" ? 3 : 4)))
    word = (st == "built" ? "built" : (st == "planned" ? "planned" : (st == "doc" ? "not planned" : "prospect")))
    label = (id != "" ? id " " : "") (ititle[i] != "" ? ititle[i] : "(untitled)")
    if (isec[i] == "doc") { add(2, ipath[i], st, w); additem(2, gi, label, "", word) }
    add(3, ipath[i], st, w)
    # Bar 3 lists only what bar 2 does not: the items of the Prospects section.
    if (isec[i] != "doc") additem(3, gi, label, "", word)
  }

  if (CHECK) {
    for (i = 1; i <= nmsg; i++) print msg[i]
    print "@COUNT\t" (nchecked + 0) "\t" (nleaf + shipped + 0)
    exit (fails > 0 ? 1 : 0)
  }

  jname[1] = "plan"; jname[2] = "docs"; jname[3] = "potential"
  # --line: the project, then per bar its name, its cells and the percentage done or built; a dash
  # for a bar with nothing (no plan, no map, an empty map).
  if (LINE) {
    out = PROJECT " "
    for (b = 1; b <= 3; b++) {
      n = setv(b, "")
      total = v[1] + v[2] + (b > 1 ? v[3] : 0) + (b == 3 ? v[4] : 0)
      if (total == 0 || (b > 1 && !hasledger)) seg = jname[b] " -"
      else { bar = barstr(b, ""); alloc(n, 100, 1); seg = jname[b] " " bar " " c[1] "%" }
      out = out (b == 1 ? " " : " " MID " ") seg
    }
    # Still one line: a malformed map is said in a few words at its end.
    if (fails > 0) out = out " " MID " map: " fails " format " (fails == 1 ? "problem" : "problems")
    print out
    exit 0
  }
  if (HTML) {
    htitle[1] = "Plan"; htitle[2] = "Docs"; htitle[3] = "Potential"
    hq[1] = "How much of the current plan is done? Counted in tasks."
    hq[2] = "How much of what the documentation describes is built, planned, or not planned yet? Weighted by size."
    hq[3] = "How much could the project achieve, and how much of that is not documented yet? An estimate, weighted by size."
    hstage[1, 1] = "done"; hstage[1, 2] = "not done"
    for (b = 2; b <= 3; b++) { hstage[b, 1] = "built"; hstage[b, 2] = "planned"; hstage[b, 3] = "not planned"; hstage[b, 4] = "not documented" }
    print "<!doctype html>"
    print "<html lang=\"en\">"
    print "<head>"
    print "<meta charset=\"utf-8\">"
    print "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">"
    print "<title>Progress " MID " " hesc(PROJECT) "</title>"
    print "<style>"
    print ":root{color-scheme:light dark;--plane:#f9f9f9;--surface:#ffffff;--ink:#191919;--ink2:#666666;--line:#e7e7e7;--s1:#0f4a96;--s2:#2370cd;--s3:#519ced;--s4:#84b9f3}"
    print "@media (prefers-color-scheme: dark){:root{--plane:#0b0b0b;--surface:#191919;--ink:#efefef;--ink2:#9c9c9c;--line:#303030;--s1:#84b9f3;--s2:#519ced;--s3:#2370cd;--s4:#1757ac}}"
    print "*{box-sizing:border-box}"
    print "body{margin:0;background:var(--plane);color:var(--ink);font:15px/1.45 system-ui,-apple-system,\"Segoe UI\",Roboto,sans-serif}"
    print "main{max-width:62rem;margin:0 auto;padding:2rem 1.25rem 3rem}"
    print "h1{font-size:1.5rem;margin:0}"
    print ".sub{margin:.15rem 0 1rem;color:var(--ink2)}"
    print ".legend{list-style:none;display:flex;flex-wrap:wrap;gap:.35rem 1.25rem;margin:0 0 1.5rem;padding:0;color:var(--ink2);font-size:.87rem}"
    print ".legend i,.items i{display:inline-block;width:.7rem;height:.7rem;border-radius:2px;margin-right:.45rem}"
    print ".bar{background:var(--surface);border:1px solid var(--line);border-radius:10px;padding:1.1rem 1.25rem .6rem;margin:0 0 1rem}"
    print "h2{font-size:1.05rem;margin:0}"
    print ".q,.empty,footer{color:var(--ink2);font-size:.87rem}"
    print ".q{margin:.1rem 0 .8rem}"
    print ".row,summary,.srow{display:grid;gap:.9rem;align-items:center}"
    print ".row>*,summary>*,.srow>*{min-width:0}"
    print ".row{grid-template-columns:minmax(6rem,1fr) minmax(12rem,24rem);padding-bottom:.7rem}"
    print "summary,.srow{grid-template-columns:minmax(8rem,15rem) minmax(6rem,1fr) minmax(12rem,24rem);padding:.45rem 0;margin:0}"
    print "summary{cursor:pointer;list-style:none}"
    print ".name.leaf::before{content:\"\"}"
    print "summary::-webkit-details-marker{display:none}"
    print ".name{display:flex;align-items:baseline;overflow-wrap:anywhere;min-width:0}"
    print ".name::before{content:\"\\25B8\";flex:0 0 1.1em;color:var(--ink2)}"
    print "details[open]>summary .name::before{content:\"\\25BE\"}"
    print ".track{display:flex;gap:2px;height:8px;border-radius:4px;overflow:hidden;min-width:0}"
    print ".track span{min-width:2px}"
    print ".s1{background:var(--s1)}.s2{background:var(--s2)}.s3{background:var(--s3)}.s4{background:var(--s4)}"
    print ".nums{color:var(--ink2);font-size:.87rem;font-variant-numeric:tabular-nums}"
    print ".row .nums{color:var(--ink)}"
    print ".sec{border-top:1px solid var(--line)}"
    print ".sec .sec{margin-left:1.25rem}"
    print ".items{list-style:none;margin:0 0 .6rem 1.1rem;padding:0;font-size:.9rem}"
    print ".items li{padding:.12rem 0;overflow-wrap:anywhere}"
    print ".st{color:var(--ink2);font-size:.82rem;margin-left:.35rem}"
    print "footer{margin-top:1.25rem}"
    print "@media (max-width:42rem){.row,summary,.srow{grid-template-columns:1fr;gap:.3rem}}"
    print "</style>"
    print "</head>"
    print "<body>"
    print "<main>"
    print "<header>"
    print "<h1>" hesc(PROJECT) "</h1>"
    print "<p class=\"sub\">Progress in three horizons" (updated != "" ? " " MID " map updated " hesc(updated) : "") "</p>"
    print "<ul class=\"legend\">"
    print "<li class=\"key\"><i class=\"s1\"></i>done or built</li>"
    print "<li class=\"key\"><i class=\"s2\"></i>planned</li>"
    print "<li class=\"key\"><i class=\"s3\"></i>documented, not planned</li>"
    print "<li class=\"key\"><i class=\"s4\"></i>prospect, not documented</li>"
    print "</ul>"
    print "</header>"
    for (b = 1; b <= 3; b++) {
      print "<section class=\"bar\" id=\"" jname[b] "\">"
      print "<h2>" b " " htitle[b] "</h2>"
      print "<p class=\"q\">" hq[b] "</p>"
      setv(b, "")
      total = v[1] + v[2] + v[3] + (b == 3 ? v[4] : 0)
      if (b == 1 && v[1] + v[2] == 0) print "<p class=\"empty\">No plan found" (LOOKED != "" ? " (looked for " hesc(LOOKED) ")" : "") ".</p>"
      else if (b > 1 && !hasledger) print "<p class=\"empty\">Not analysed yet: run /progress to build the map.</p>"
      else if (b > 1 && total == 0) print "<p class=\"empty\">Nothing here yet.</p>"
      else {
        print "<div class=\"row\">" htrack(b, "", "div", htitle[b]) hnums(b, "", 1) "</div>"
        hitems(b, "")
        n = nk[b, ""]
        for (i = 1; i <= n; i++) hsection(b, kids[b, "", i])
        if (b == 3) print "<p class=\"q\">The documented capabilities are listed under 2 Docs; here only the prospects are.</p>"
      }
      print "</section>"
    }
    if (fails > 0) print "<footer><p>The map has " fails " format " (fails == 1 ? "problem" : "problems") ", so these numbers may be off: run progress.sh --check.</p></footer>"
    print "<footer><p>Plan counts tasks. Docs and Potential count capabilities weighted by size (S 1, M 2, L 3, XL 5). Potential is an estimate. Written by progress.sh --html.</p></footer>"
    print "</main>"
    print "</body>"
    print "</html>"
    exit 0
  }
  if (JSON) {
    print "{"
    print "  \"project\": " jstr(PROJECT) ","
    print "  \"updated\": " (updated != "" ? jstr(updated) : "null") ","
    print "  \"bars\": ["
    for (b = 1; b <= 3; b++) {
      setv(b, "")
      state = "ok"
      if (b == 1 && v[1] + v[2] == 0) state = "no plan"
      if (b > 1 && !hasledger) state = "not analysed"
      else if (b > 1 && v[1] + v[2] + v[3] + (b == 3 ? v[4] : 0) == 0) state = "empty"
      nj = 0; jsections(b, "")
      head = "    {\"id\":" b ",\"name\":\"" jname[b] "\",\"unit\":\"" (b == 1 ? "task" : "capability") "\",\"state\":\"" state "\"," jnums(b, "") ",\"sections\":["
      if (nj == 0) print head "]}" (b < 3 ? "," : "")
      else {
        print head
        for (i = 1; i <= nj; i++) print "      " jline[i] (i < nj ? "," : "")
        print "    ]}" (b < 3 ? "," : "")
      }
    }
    print "  ]"
    print "}"
    exit 0
  }

  rt[1] = "1 PLAN"; rt[2] = "2 DOCS"; rt[3] = "3 POTENTIAL"
  nrow = 0
  for (b = 1; b <= 3; b++) {
    nrow++; rb[nrow] = b; rk[nrow] = ""; rroot[nrow] = 1; rlab[nrow] = rt[b]
    build(b, "", 0)
  }
  labw = 12
  for (i = 1; i <= nrow; i++) if (dlen(rlab[i]) > labw) labw = dlen(rlab[i])
  print "PROGRESS  " PROJECT (updated != "" ? "  (map updated " updated ")" : "")
  for (i = 1; i <= nrow; i++) {
    b = rb[i]
    if (rroot[i]) {
      print ""
      setv(b, "")
      if (b == 1 && v[1] + v[2] == 0) { print pad(rlab[i], labw) "  no plan found" (LOOKED != "" ? " (looked for " LOOKED ")" : ""); continue }
      if (b > 1 && !hasledger) { print pad(rlab[i], labw) "  not analysed yet: " LEDGER " is missing, run /progress"; continue }
    }
    print pad(rlab[i], labw) "  " barstr(b, rk[i]) "  " rowtext(b, rk[i], rroot[i])
    for (j = 1; j <= nit[b, rk[i]]; j++) print rep(" ", 2 * rlev[i] + 4) it[b, rk[i], j]
  }
  print ""
  print G[1] " done or built   " G[2] " planned   " G[3] " documented, not planned   " G[4] " prospect, not documented"
  print "Plan counts tasks. Docs and Potential count capabilities weighted by size (S 1, M 2, L 3, XL 5). Potential is an estimate."
  if (fails > 0) print "The map has " fails " format " (fails == 1 ? "problem" : "problems") ": run progress.sh --check"
}
' "${args[@]}")"
rc=$?

if [ "$check" -eq 0 ]; then
  [ -n "$out" ] && printf '%s\n' "$out"
  # awk itself failing (not a finding about the map) must not look like success to a script.
  if [ "$rc" -ne 0 ]; then echo "progress.sh: awk failed with exit $rc" >&2; exit 2; fi
  exit 0
fi

if [ ! -f "$ledger" ]; then echo "FAIL C0: $ledger not found"; exit 1; fi
npaths=0; nwarn=0; summary=""
if [ -n "$missing" ]; then echo "WARN W4: plan source not found: $missing"; nwarn=$((nwarn + 1)); fi
while IFS= read -r l; do
  case "$l" in
    "@PATH"*)
      id="$(printf '%s' "$l" | cut -f2)"; p="$(printf '%s' "$l" | cut -f3)"
      npaths=$((npaths + 1))
      if [ ! -e "$root/$p" ]; then echo "WARN W1: $id: path not found: $p"; nwarn=$((nwarn + 1)); fi ;;
    "@COUNT"*) summary="$(printf '%s' "$l" | cut -f2) map items, $(printf '%s' "$l" | cut -f3) plan tasks" ;;
    "") ;;
    "WARN "*) echo "$l"; nwarn=$((nwarn + 1)) ;;
    *) echo "$l" ;;
  esac
done <<< "$out"
summary="$summary, $npaths cited paths"
if [ "$rc" -ne 0 ]; then echo "check: failed ($summary)"; exit 1; fi
# --strict: a warning fails the run too, so a CI step can stop on a stale map.
if [ "$strict" -eq 1 ] && [ "$nwarn" -gt 0 ]; then
  if [ "$nwarn" -eq 1 ]; then echo "check: failed (strict: 1 warning; $summary)"; else echo "check: failed (strict: $nwarn warnings; $summary)"; fi
  exit 1
fi
echo "check: ok ($summary)"
exit 0
