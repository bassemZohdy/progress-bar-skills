#!/usr/bin/env bash
# issues-to-plan.sh - turn a GitHub issue list into the "## Plan" section of a progress map.
# Reads tab-separated lines on stdin and prints the section on stdout. Read-only, no network of its own.
#
# Usage:
#   gh issue list --state all --limit 500 --json number,state,stateReason,milestone,title \
#     --jq '.[] | [.number, .state, (.stateReason // ""), (.milestone.title // ""), .title] | @tsv' \
#     | bash issues-to-plan.sh
#
# Columns: number, state (OPEN or CLOSED), state reason, milestone title (may be empty), title.
# One "###" group per milestone in order of first appearance, issues without a milestone last.
# OPEN is [ ], CLOSED is [x], CLOSED as NOT_PLANNED or DUPLICATE is [-] (kept, counted nowhere).
# Any line it cannot read, or no line at all (gh failed, or nothing matched), fails the run with exit 1
# and prints no section. gh returns at most --limit issues: raise it for a larger tracker.
# Needs only bash and awk.
progress_skill_version="0.1.0"
if [ "${1:-}" = "--version" ]; then echo "issues-to-plan.sh $progress_skill_version"; exit 0; fi
if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 0; fi

LC_ALL=C awk -F '\t' -v MID='·' '
# (No apostrophes anywhere in this awk program: it sits inside single quotes.)
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
# Undo the escapes of jq @tsv and keep the text on one line; " · " separates fields in a map, so it may not stay.
function text(s,    sep, i) {
  # An escaped backslash comes first, so that "\\n" stays a backslash and an n, not a line break.
  gsub(/\\\\/, "\001", s)
  gsub(/\\t/, " ", s); gsub(/\\n/, " ", s); gsub(/\\r/, " ", s)
  gsub(/\001/, "\\", s)
  sep = " " MID " "
  while ((i = index(s, sep)) > 0) s = substr(s, 1, i - 1) " - " substr(s, i + length(sep))
  return trim(s)
}
function die(msg) { print "issues-to-plan.sh: line " NR ": " msg > "/dev/stderr"; bad = 1 }
{
  sub(/\r$/, "")
  if ($0 == "") next
  if (NF < 5) { die("expected 5 tab-separated columns, found " NF); next }
  if ($1 !~ /^[0-9]+$/) { die("the first column is not an issue number: \"" $1 "\""); next }
  state = toupper($2); reason = toupper($3)
  if (state == "OPEN") mark = " "
  else if (state == "CLOSED") mark = (reason == "NOT_PLANNED" || reason == "DUPLICATE") ? "-" : "x"
  else { die("unknown state \"" $2 "\" (expected OPEN or CLOSED)"); next }
  title = $5
  for (i = 6; i <= NF; i++) title = title " " $i
  group = text($4)
  if (group == "") group = NONE
  if (group != NONE && !(group in seen)) { seen[group] = 1; order[++ngroups] = group }
  n = ++count[group]
  line[group, n] = "- [" mark "] **GH-" $1 "** " text(title)
}
END {
  if (bad) exit 1
  if (ngroups == 0 && count[NONE] == 0) {
    print "issues-to-plan.sh: no issues on stdin (did gh fail, or does the filter match nothing?)" > "/dev/stderr"
    exit 1
  }
  print "## 🗺️ Plan"
  print ""
  print "Transcribed from GitHub issues."
  if (count[NONE] > 0) order[++ngroups] = NONE
  for (g = 1; g <= ngroups; g++) {
    print ""
    print "### " order[g]
    print ""
    for (i = 1; i <= count[order[g]]; i++) print line[order[g], i]
  }
}
' NONE="No milestone"
