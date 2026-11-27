#!/usr/bin/env bash
# progress-history.sh - the three progress bars over time, from the git history. Read-only: it only
# runs "git log" and "git show", and writes nothing outside a temporary folder that it removes.
# Usage: bash progress-history.sh [--limit N] [--daily] [--ascii] [--width N] [PROGRESS.md]
#
# One row per commit that touched the map or one of its plan sources and changed a number, oldest
# first: the date, the commit, and for each bar its cells, its percentage done or built, and the
# tasks done (bar 1) or the number of items (bars 2 and 3). A last row "now" shows the working tree
# when it differs from the newest commit.
#
# --limit N  look at the newest N commits (default 30); with --daily, the newest N days.
# --daily    look at the last commit of each day only.
# --width N  cells per bar (default 12).  --ascii  ASCII bars.
# Each row is drawn by progress.sh, which must sit next to this script, from the files as they were
# in that commit. Exit codes: 0 ok, 2 bad usage, no git repository, or no map here or in the history.
# Needs bash, awk, sed, grep, tr, tail, mktemp and git.
progress_skill_version="0.1.0"

limit=30; daily=0; ascii=0; width=12; ledger=""
while [ $# -gt 0 ]; do
  case "$1" in
    --version) echo "progress-history.sh $progress_skill_version"; exit 0 ;;
    -h|--help) sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    --daily) daily=1 ;;
    --ascii) ascii=1 ;;
    --limit) shift; limit="${1:-}" ;;
    --width) shift; width="${1:-}" ;;
    -*) echo "progress-history.sh: unknown option $1" >&2; exit 2 ;;
    *) ledger="$1" ;;
  esac
  shift
done
case "$limit" in ''|*[!0-9]*|0) echo "progress-history.sh: --limit needs a number above 0" >&2; exit 2 ;; esac
case "$width" in ''|*[!0-9]*) echo "progress-history.sh: --width needs a number" >&2; exit 2 ;; esac
# Base 10 whatever the leading zeros: "08" is eight, not a broken octal number.
limit=$((10#$limit)); width=$((10#$width))
if [ "$limit" -lt 1 ]; then echo "progress-history.sh: --limit needs a number above 0" >&2; exit 2; fi
if [ "$width" -lt 8 ] || [ "$width" -gt 80 ]; then echo "progress-history.sh: --width must be 8 to 80" >&2; exit 2; fi

ledger="${ledger:-PROGRESS.md}"
here="$(cd "$(dirname "$0")" && pwd)"
R="$here/progress.sh"
if [ ! -f "$R" ]; then echo "progress-history.sh: progress.sh must sit next to this script" >&2; exit 2; fi
dir="$(cd "$(dirname "$ledger")" 2>/dev/null && pwd)" || { echo "progress-history.sh: no folder $(dirname "$ledger")" >&2; exit 2; }
name="$(basename "$ledger")"
if ! git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "progress-history.sh: $dir is not in a git repository" >&2; exit 2
fi
if [ ! -f "$dir/$name" ] && [ -z "$(git -C "$dir" log -n 1 --format=%h -- "$name" 2>/dev/null)" ]; then
  echo "progress-history.sh: no map $name here or in the history" >&2; exit 2
fi
prefix="$(git -C "$dir" rev-parse --show-prefix)"
project="$(basename "$dir")"
aflag=""; [ "$ascii" -eq 1 ] && aflag="--ascii"
tmp="$(mktemp -d)" || { echo "progress-history.sh: mktemp failed" >&2; exit 2; }
trap 'rm -rf "$tmp"' EXIT

# The plan sources a map names on its "Plan:" line, one per line.
plan_sources() {
  sed -n '/^## /q;p' "$1" | tr -d '\r' | grep -m1 -E '^([-*] )?Plan:' \
    | sed -e 's/^[-*] //' -e 's/^Plan:[[:space:]]*//' -e 's/`//g' | tr ',' '\n' \
    | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' | grep -v -E '^(none|None|NONE|-)?$'
}
# A plan source is read from a commit only when it is a relative path that stays inside the
# repository. inrepo prints that path from the repository root, without "." and ".." segments, and
# fails for anything else: an absolute path, a drive, or a path that climbs out of the repository.
inrepo() {
  case "$1" in ''|/*|*:*|*\\*) return 1 ;; esac
  printf '%s' "$prefix$1" | awk -F/ '{
    n = 0
    for (i = 1; i <= NF; i++) {
      if ($i == "" || $i == ".") continue
      if ($i == "..") { if (n == 0) exit 1; n--; continue }
      seg[++n] = $i
    }
    if (n == 0) exit 1
    o = seg[1]; for (i = 2; i <= n; i++) o = o "/" seg[i]
    print o
  }'
}
# The files of one commit, as far as the bars need them, laid out as in the repository under
# $tmp/w/r: the map and the plan sources that inrepo accepts. The copy of the map then names only
# those sources, so the renderer cannot follow a "Plan:" entry out of the temporary folder.
# Prints the path of the copied map; fails when the commit has no map.
materialize() {
  local rev="$1" root="$tmp/w/r" map s rel kept="" named=0
  rm -rf "$tmp/w"; mkdir -p "$root/$prefix" 2>/dev/null || return 1
  map="$root/$prefix$name"
  git -C "$dir" cat-file blob "$rev:$prefix$name" > "$map" 2>/dev/null || return 1
  if sed -n '/^## /q;p' "$map" | tr -d '\r' | grep -q -E '^([-*] )?Plan:'; then named=1; fi
  while IFS= read -r s; do
    rel="$(inrepo "$s")" || continue
    # cat-file blob fails on a folder, where "git show" would print its listing.
    if ( mkdir -p "$root/$(dirname "$rel")" && git -C "$dir" cat-file blob "$rev:$rel" > "$root/$rel" ) 2>/dev/null; then
      kept="${kept:+$kept, }$s"
    else
      ( [ -d "$root/$rel" ] || rm -f "$root/$rel" ) 2>/dev/null
    fi
  done < <(if [ "$named" -eq 1 ]; then plan_sources "$map"; else printf '%s\n' TODO.md ROADMAP.md CHANGELOG.md; fi)
  if [ "$named" -eq 1 ]; then
    awk -v plan="- Plan: ${kept:-none}" '
      /^## / { body = 1 }
      !body && !done && /^([-*] )?Plan:/ { print plan; done = 1; next }
      { print }' "$map" > "$map.new" && mv "$map.new" "$map"
  fi
  printf '%s\n' "$map"
}
# The three cells of a row: bar, percentage, detail, drawn by progress.sh for the map given.
cells() {
  bash "$R" --depth 0 --width "$width" $aflag "$1" 2>/dev/null | LC_ALL=C awk -v W="$width" '
    function rep(s, n,    r) { r = ""; while (n-- > 0) r = r s; return r }
    function cell(bar, pct, det) { return sprintf("%s %4s %-7s", bar, pct, det) }
    function none() { return cell(rep(" ", W), "-", "") }
    /^1 PLAN / { c1 = ($3 ~ /^(no|not|nothing)$/) ? none() : cell($3, $4, $5) }
    /^2 DOCS / { c2 = ($3 ~ /^(no|not|nothing)$/) ? none() : cell($3, $4, $(NF - 1)) }
    /^3 POTENTIAL / { c3 = ($3 ~ /^(no|not|nothing)$/) ? none() : cell($3, $4, $(NF - 1)) }
    END { print c1 "  " c2 "  " c3 }'
}

# The paths whose commits matter: the map, the usual plan files and those the map names today.
paths=("$name" TODO.md ROADMAP.md CHANGELOG.md)
current="$dir/$name"
if [ ! -f "$current" ]; then
  current="$tmp/head-map"
  git -C "$dir" show "HEAD:$prefix$name" > "$current" 2>/dev/null || : > "$current"
fi
outside=""
while IFS= read -r s; do
  if inrepo "$s" >/dev/null; then paths+=("$s"); else outside="${outside:+$outside, }$s"; fi
done < <(plan_sources "$current")

# The committer date orders the rows: it follows the log, where an author date may not (a rebase).
if [ "$daily" -eq 1 ]; then
  commits="$(git -C "$dir" log --reverse --format='%h %cd' --date=short -- "${paths[@]}" 2>/dev/null \
    | awk '{ if (NR > 1 && $2 != d) print prev; prev = $0; d = $2 } END { if (NR) print prev }' | tail -n "$limit")"
else
  commits="$(git -C "$dir" log -n "$limit" --reverse --format='%h %cd' --date=short -- "${paths[@]}" 2>/dev/null)"
fi
looked="$(printf '%s' "$commits" | grep -c .)"

gw=$((width + 13))
printf 'PROGRESS HISTORY  %s  (%s looked at)\n\n' "$project" "$looked $([ "$looked" -eq 1 ] && echo commit || echo commits)"
printf "%-10s  %-8s  %-${gw}s  %-${gw}s  %s\n" "date" "commit" "1 PLAN" "2 DOCS" "3 POTENTIAL"

last=""; printed=0
row() { printf '%-10s  %-8s  %s\n' "$1" "$2" "$3" | sed 's/[[:space:]]*$//'; }
while read -r h d; do
  [ -n "$h" ] || continue
  m="$(materialize "$h")" || continue
  c="$(cells "$m")"
  if [ "$c" != "$last" ]; then row "$d" "$h" "$c"; last="$c"; printed=$((printed + 1)); fi
done <<< "$commits"
# The working tree, when it shows other numbers than the newest commit.
if [ -f "$dir/$name" ]; then
  c="$(cells "$dir/$name")"
  if [ "$c" != "$last" ]; then row "now" "worktree" "$c"; printed=$((printed + 1)); fi
fi
[ "$printed" -gt 0 ] || echo "(no commit holds $name yet)"
if [ -n "$outside" ]; then
  echo
  echo "Note: the map names a plan source outside the repository ($outside). It has no history, so"
  echo "only the row \"now\" counts it."
fi

echo
if [ "$ascii" -eq 1 ]; then echo "# done or built   = planned   - documented, not planned   . prospect, not documented"
else echo "█ done or built   ▒ planned   ░ documented, not planned   · prospect, not documented"; fi
echo "Each bar: percentage done or built, then tasks done (plan) or the number of items (docs, potential)."
exit 0
