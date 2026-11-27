#!/usr/bin/env bash
# FEAT-005: progress.sh --json prints the three bars with their sub-sections, counts, weights and
# percentages as one JSON document. Checked on tests/fixtures/sample and on small maps built here.
cd "$(dirname "$0")/.." || exit 2
S=plugin/skills/progress/scripts/progress.sh
M=tests/fixtures/sample/PROGRESS.md
pass=0; failed=0; skipped=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }
skip() { skipped=$((skipped + 1)); echo "SKIP $1"; }
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# A JSON parser, when the machine has one: jq, else node.
parses() {
  if command -v jq >/dev/null 2>&1; then jq -e . >/dev/null 2>&1 < "$1"
  elif command -v node >/dev/null 2>&1; then node -e 'JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"))' "$1" >/dev/null 2>&1
  else return 2; fi
}
valid() {
  parses "$1"; case $? in
    0) ok "$2" ;;
    2) skip "$2 (no jq and no node on this machine)" ;;
    *) bad "$2"; head -c 600 "$1"; echo ;;
  esac
}

bash "$S" --json "$M" > "$tmp/sample.json"; rc=$?
text="$(bash "$S" --ascii "$M")"
if [ "$rc" -eq 0 ] && [ -s "$tmp/sample.json" ]; then ok "--json prints a document"; else bad "--json prints a document (exit $rc)"; fi
valid "$tmp/sample.json" "the document parses as JSON"

# The line of one bar ("id":N) and of one sub-section (by its path).
jbar() { grep -E "^ *\{\"id\":$1," "$tmp/sample.json"; }
jsec() { awk -v id="$1" -v path="$2" 'index($0, "{\"id\":" id ",") { on = 1; next } on && index($0, "{\"id\":") { on = 0 } on && index($0, "\"path\":" path ",")' "$tmp/sample.json"; }
has() { if printf '%s' "$1" | grep -qF -- "$2"; then ok "$3"; else bad "$3: no $2 in: $1"; fi; }

# 1. The same counts and percentages as the text bars.
#    1 PLAN  60%  6/10 tasks done . 1 active . 1 blocked
has "$(jbar 1)" '"name":"plan","unit":"task","state":"ok"' "bar 1 is the plan, in tasks"
has "$(jbar 1)" '"count":{"done":6,"active":1,"blocked":1,"open":2}' "bar 1 counts"
has "$(jbar 1)" '"percent":{"done":60,"not_done":40}' "bar 1 percentages"
#    2 DOCS  26% built . 37% planned . 37% not planned . 10 items
has "$(jbar 2)" '"count":{"built":3,"planned":3,"not_planned":4}' "bar 2 counts"
has "$(jbar 2)" '"weight":{"built":5,"planned":7,"not_planned":7}' "bar 2 weights"
has "$(jbar 2)" '"percent":{"built":26,"planned":37,"not_planned":37}' "bar 2 percentages"
#    3 POTENTIAL  20% built . 24% planned . 23% not planned . 33% not documented . 14 items
has "$(jbar 3)" '"count":{"built":4,"planned":3,"not_planned":4,"not_documented":3}' "bar 3 counts"
has "$(jbar 3)" '"weight":{"built":6,"planned":7,"not_planned":7,"not_documented":10}' "bar 3 weights"
has "$(jbar 3)" '"percent":{"built":20,"planned":24,"not_planned":23,"not_documented":33}' "bar 3 percentages"
# The percentages in the document are the ones the text prints, bar by bar.
for n in 1 2 3; do
  t="$(printf '%s\n' "$text" | grep -E "^$n " | grep -oE '[0-9]+%' | tr -d '%' | tr '\n' ' ')"
  j="$(jbar "$n" | sed 's/.*"percent":{\([^}]*\)}.*/\1/' | grep -oE '[0-9]+' | tr '\n' ' ')"
  [ "$n" = 1 ] && t="${t%% *} " && j="${j%% *} "
  if [ -n "$t" ] && [ "$t" = "$j" ]; then ok "bar $n: text and JSON percentages agree ($j)"; else bad "bar $n: text '$t' JSON '$j'"; fi
done

# 2. Sub-sections: one per row of the text, nested ones with their full path and uncut label.
rows="$(printf '%s\n' "$text" | grep -cE '^ +[^ ]')"
secs="$(grep -c '"path":\[' "$tmp/sample.json")"
if [ "$rows" = "$secs" ]; then ok "one sub-section per text row ($secs)"; else bad "text has $rows sub-section rows, JSON $secs"; fi
has "$(jsec 1 '["sync"]')" '"count":{"done":1,"active":1,"blocked":0,"open":1}' "plan sub-section sync"
has "$(jsec 1 '["sync","FEAT-004 Sync notes between devices"]')" '"percent":{"done":33,"not_done":67}' "nested plan sub-section, label not cut"
has "$(jsec 2 '["Sync","Conflicts"]')" '"count":{"built":0,"planned":1,"not_planned":0}' "nested map sub-section"
has "$(jsec 3 '["Integrations"]')" '"weight":{"built":1,"planned":0,"not_planned":0,"not_documented":2}' "bar 3 sub-section weights"
# A sub-section carries the percentage its text row prints.
#   Sync  0%  0 built . 2 planned . 1 not planned   (bar 2);   Search  33%  ...   (bar 3)
pct_of() { printf '%s\n' "$text" | awk -v bar="$1 " -v name="$2" 'index($0, bar) == 1 { on = 1; next } on && $0 == "" { on = 0 } on && $1 == name { print $3; exit }' | tr -d '%'; }
has "$(jsec 2 '["Sync"]')" "\"percent\":{\"built\":$(pct_of 2 Sync),\"planned\":63,\"not_planned\":37}" "bar 2 sub-section percentages match its row"
has "$(jsec 3 '["Search"]')" "\"percent\":{\"built\":$(pct_of 3 Search),\"planned\":0,\"not_planned\":17,\"not_documented\":50}" "bar 3 sub-section percentages match its row"
if [ "$(bash "$S" --json --depth 0 "$M" | grep -c '"path":\[')" = 0 ]; then ok "--depth 0 gives no sub-sections"; else bad "--depth 0 still has sub-sections"; fi
has "$(grep -E '"project"|"updated"' "$tmp/sample.json" | tr -d '\n')" '"project": "sample",  "updated": "2026-11-20"' "project and date"

# 3. A quote, a backslash or a tab in a label stays valid JSON.
printf '# Plan\n\n## Say "hi" \\ there\n\n- [x] one\n- [ ] two\n' > "$tmp/TODO.md"
printf '# Progress Map\n\n- Plan: TODO.md\n\n## Documented\n\n### Path C:\\temp and a "quote"\n\n- [ ] **DOC-001** · M · An item\n  - Source: TODO.md\n\n## Prospects\n' > "$tmp/PROGRESS.md"
bash "$S" --json "$tmp/PROGRESS.md" > "$tmp/odd.json"
valid "$tmp/odd.json" "labels with a quote and a backslash parse as JSON"
has "$(cat "$tmp/odd.json")" '"path":["Say \"hi\" \\ there"]' "the plan label is escaped"
has "$(cat "$tmp/odd.json")" '"path":["Path C:\\temp and a \"quote\""]' "the map label is escaped"
# A tab or another control character may not reach the document raw: it becomes a space.
printf '# Plan\n\n## A\ttab and a \001 control\n\n- [ ] one\n' > "$tmp/TODO.md"
bash "$S" --json "$tmp/PROGRESS.md" > "$tmp/ctl.json"
valid "$tmp/ctl.json" "a label with control characters parses as JSON"
if LC_ALL=C grep -q "$(printf '[\001\t]')" "$tmp/ctl.json"; then bad "a control character reached the document"; else ok "control characters do not reach the document"; fi
has "$(cat "$tmp/ctl.json")" '"path":["A tab and a   control"]' "control characters became spaces"

# A map without any counted item is its own state, so a badge can tell empty from 0%.
printf '# Progress Map\n\n- Plan: none\n\n## Documented\n\n## Prospects\n' > "$tmp/PROGRESS.md"
bash "$S" --json "$tmp/PROGRESS.md" > "$tmp/emptymap.json"
if [ "$(grep -c '"state":"empty"' "$tmp/emptymap.json")" = 2 ]; then ok "an empty map has the state empty"; else bad "state of an empty map"; cat "$tmp/emptymap.json"; fi

# 4. A missing plan and a missing map are states, not errors.
mkdir "$tmp/empty"
bash "$S" --json "$tmp/empty/PROGRESS.md" > "$tmp/none.json"; rc=$?
valid "$tmp/none.json" "a project without plan and map still gives valid JSON"
if [ "$rc" -eq 0 ] && grep -q '"id":1,"name":"plan","unit":"task","state":"no plan"' "$tmp/none.json" && [ "$(grep -c '"state":"not analysed"' "$tmp/none.json")" = 2 ]; then ok "states: no plan, not analysed"
else bad "states of an empty project (exit $rc)"; cat "$tmp/none.json"; fi

# 5. The text output does not change, and --check wins over --json.
if [ "$(bash "$S" --check --json "$M")" = "$(bash "$S" --check "$M")" ]; then ok "--check ignores --json"; else bad "--check with --json differs"; fi

echo "$pass passed, $failed failed$([ "$skipped" -gt 0 ] && echo ", $skipped skipped")"
if [ "$skipped" -gt 0 ] && [ -n "${CI:-}" ]; then echo "a skip fails under CI"; exit 1; fi
[ "$failed" -eq 0 ]
