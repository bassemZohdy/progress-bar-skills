#!/usr/bin/env bash
# FEAT-007: progress.sh --html prints a self-contained status page: the three bars, one collapsible
# row per sub-section and the items behind it. Checked on tests/fixtures/sample and on small maps.
cd "$(dirname "$0")/.." || exit 2
S=plugin/skills/progress/scripts/progress.sh
M=tests/fixtures/sample/PROGRESS.md
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
P="$tmp/page.html"

bash "$S" --html "$M" > "$P"; rc=$?
text="$(bash "$S" --ascii "$M")"
has() { if grep -qF -- "$1" "$2"; then ok "$3"; else bad "$3: no '$1'"; fi; }
hasnt() { if grep -qiE -- "$1" "$2"; then bad "$3"; grep -iE -- "$1" "$2" | head -3; else ok "$3"; fi; }
count() { grep -oF -- "$1" "$2" | wc -l | tr -d ' '; }

# 1. One complete HTML document.
if [ "$rc" -eq 0 ] && [ "$(head -n 1 "$P")" = "<!doctype html>" ] && [ "$(tail -n 1 "$P")" = "</html>" ]; then ok "--html prints a whole document"; else bad "--html prints a whole document (exit $rc)"; fi
# Every element that is opened is closed, and nothing is closed that was not opened (meta is void).
unbalanced() {
  LC_ALL=C awk '
  { line = $0
    while (match(line, /<\/?[a-z][a-z0-9]*/)) {
      tag = substr(line, RSTART, RLENGTH); line = substr(line, RSTART + RLENGTH)
      if (tag ~ /^<\//) { closed[substr(tag, 3)]++; seen[substr(tag, 3)] = 1 } else { opened[substr(tag, 2)]++; seen[substr(tag, 2)] = 1 }
    } }
  END { for (t in seen) if (t != "meta" && opened[t] + 0 != closed[t] + 0) printf "%s(%d/%d) ", t, opened[t], closed[t] }' "$1"
}
u="$(unbalanced "$P")"
if [ -z "$u" ]; then ok "every element is closed"; else bad "unbalanced elements: $u"; fi

# 2. Self-contained: nothing is loaded, nothing runs.
hasnt 'https?://' "$P" "no URL in the page"
hasnt '<script|<link|<img|<iframe|<object|<embed|<base|<a | src=| href=|srcset|http-equiv|@import|url\(' "$P" "no script, link, image, frame or import"
has '<style>' "$P" "the style is inline"
has 'prefers-color-scheme: dark' "$P" "a dark palette is selected by the browser setting"

# 3. The three bars, each with the numbers its text row prints.
for id in plan docs potential; do has "<section class=\"bar\" id=\"$id\">" "$P" "the $id bar has its section"; done
for n in 1 2 3; do
  # The same numbers; where the text has two spaces after the leading percentage, the page has a dot.
  nums="$(printf '%s\n' "$text" | grep -E "^$n " | sed -E 's/^[0-9] [A-Z]+ +[#=.-]+ +//; s/  +/ /g; s/^([0-9]+%) ([0-9])/\1 · \2/')"
  if [ -n "$nums" ] && grep -qF -- "<span class=\"nums\">$nums</span>" "$P"; then ok "bar $n prints: $nums"; else bad "bar $n does not print: $nums"; fi
done
has '<title>Progress · sample</title>' "$P" "the title names the project"
has 'map updated 2026-11-20' "$P" "the date of the map is shown"

# 4. Segments are sized by weight, and a stage with nothing draws nothing.
seg() { grep -F -- "$1" "$P" | head -n 1 | grep -oE 'class="s[1-4]" style="flex-grow:[0-9]+"' | sed -E 's/class="(s[1-4])" style="flex-grow:([0-9]+)"/\1=\2/' | tr '\n' ' '; }
want() { if [ "$(seg "$1")" = "$2" ]; then ok "$3"; else bad "$3: got '$(seg "$1")'"; fi; }
want '<div class="track" role="img" aria-label="Plan:' 's1=6 s2=4 ' "bar 1: 6 done, 4 not done"
want '<div class="track" role="img" aria-label="Docs:' 's1=5 s2=7 s3=7 ' "bar 2: weights 5, 7, 7"
want '<div class="track" role="img" aria-label="Potential:' 's1=6 s2=7 s3=7 s4=10 ' "bar 3: weights 6, 7, 7, 10"
want 'data-path="plan/main"' 's2=2 ' "a sub-section with nothing done has no done segment"
want 'data-path="potential/Integrations"' 's1=1 s4=2 ' "a sub-section skips the stages it lacks"
if [ "$(count '<li class="key">' "$P")" = 4 ]; then ok "the legend names the four stages"; else bad "the legend has $(count '<li class="key">' "$P") entries"; fi

# 5. One row per sub-section of the text, nested ones inside their parent.
rows="$(printf '%s\n' "$text" | grep -cE '^ +[^ ]')"
if [ "$(count 'class="sec" data-path="' "$P")" = "$rows" ]; then ok "one row per sub-section ($rows)"; else bad "text has $rows sub-section rows, the page $(count 'class="sec" data-path="' "$P")"; fi
paths="$(grep -oE 'class="sec" data-path="[^"]*"' "$P" | sort | uniq | wc -l | tr -d ' ')"
if [ "$paths" = "$rows" ]; then ok "every sub-section row has its own path"; else bad "$paths distinct paths for $rows rows"; fi
# A sub-section row prints the numbers of its own text row, not those of its bar.
subnums() { if grep -F -- "data-path=\"$1\"" "$P" | grep -qF -- "<span class=\"nums\">$2</span>"; then ok "row $1 prints: $2"; else bad "row $1 does not print: $2"; fi; }
subnums 'plan/sync' '33% · 1/3 · 1 active'
subnums 'docs/Notes' '60% · 2 built · 1 not planned'
subnums 'potential/Search' '33% · 1 built · 1 not planned · 1 prospect'
# A row with items or nested rows opens; a row with nothing behind it is plain.
if grep -qF '<details class="sec" data-path="docs/Notes">' "$P" && grep -qF '<div class="sec" data-path="potential/Notes">' "$P"; then ok "only a row with something behind it is collapsible"; else bad "collapsible and plain rows"; fi
has 'data-path="docs/Sync/Conflicts"' "$P" "a nested sub-section carries its path"
nested="$(awk 'index($0, "data-path=\"docs/Sync\"") { on = 1 } on && index($0, "data-path=\"docs/Sync/Conflicts\"") { print "inside"; exit } on && index($0, "data-path=\"docs/Export\"") { print "after"; exit }' "$P")"
if [ "$nested" = "inside" ]; then ok "Conflicts is nested inside Sync"; else bad "Conflicts is not inside Sync ($nested)"; fi

# 6. Every item once, with its stage in words; the dropped one nowhere.
miss=""
for id in DOC-001 DOC-002 DOC-003 DOC-004 DOC-005 DOC-006 DOC-007 DOC-008 DOC-009 DOC-010 IDEA-001 IDEA-002 IDEA-003 IDEA-005 \
          FEAT-004.1 FEAT-004.2 FEAT-004.3 FIX-005 FEAT-006 FEAT-001 FEAT-002 FIX-003; do
  [ "$(count "<span class=\"t\">$id " "$P")" = 1 ] || miss="$miss $id"
done
if [ -z "$miss" ]; then ok "every item is listed once"; else bad "not listed exactly once:$miss"; fi
if grep -q '<ul class="items"></ul>' "$P" || [ "$(count '<ul class="items">' "$P")" != "$(grep -c '^</ul>$' "$P" | awk '{ print $1 - 1 }')" ]; then bad "an item list is empty or unclosed"; else ok "no empty item list"; fi
if [ "$(grep -c '^<li><i class="s[1-4]"></i>' "$P")" = 22 ]; then ok "and there are no other items (22)"; else bad "the page lists $(grep -c '^<li><i class="s[1-4]"></i>' "$P") items, expected 22"; fi
hasnt 'IDEA-004' "$P" "the dropped item is nowhere"
has '<span class="t">DOC-003 Attach files to a note</span> <span class="st">not planned</span>' "$P" "an item says its stage in words"
has '<span class="t">FIX-005 Search crashes on an empty index</span> <span class="st">blocked</span>' "$P" "a blocked task says so"
has '<span class="t">FEAT-001 Create, edit and delete notes</span> <span class="st">done, 3 tasks</span>' "$P" "a shipped entry counts its tasks"
has '<span class="t">IDEA-001 Shared notebooks for teams</span> <span class="st">prospect</span>' "$P" "a prospect says so"

# 7. Markup in a label or title is text, never markup.
printf '# Plan\n\n## A <b>bold</b> & "quoted" group\n\n- [ ] <script>alert(1)</script> task\n' > "$tmp/TODO.md"
printf '# Progress Map\n\n- Plan: TODO.md\n- Updated: <i>today</i>\n\n## Documented\n\n### Tags <em> & more\n\n- [ ] **DOC-001** · M · An <img src=x onerror=alert(1)> item\n  - Source: TODO.md\n\n## Prospects\n' > "$tmp/PROGRESS.md"
bash "$S" --html "$tmp/PROGRESS.md" > "$tmp/odd.html"
hasnt '<script|<img|<b>|<em>|<i>today' "$tmp/odd.html" "markup from the map and the plan is escaped"
has '&lt;script&gt;alert(1)&lt;/script&gt; task' "$tmp/odd.html" "an escaped task title"
has 'A &lt;b&gt;bold&lt;/b&gt; &amp; &quot;quoted&quot; group' "$tmp/odd.html" "an escaped group label"
has 'data-path="plan/A &lt;b&gt;bold&lt;/b&gt; &amp; &quot;quoted&quot; group"' "$tmp/odd.html" "an escaped attribute"

u="$(unbalanced "$tmp/odd.html")"
if [ -z "$u" ]; then ok "the page with hostile text is still balanced"; else bad "hostile text unbalanced the page: $u"; fi
# The folder name, the plan sources named on the map and a changelog entry are project text too.
mkdir "$tmp/a&b <x>"
printf '# Changelog\n\n## [Unreleased]\n\n- Added <u>underline</u> & "more"\n' > "$tmp/a&b <x>/CHANGELOG.md"
printf '# Progress Map\n\n- Plan: CHANGELOG.md\n\n## Documented\n\n## Prospects\n' > "$tmp/a&b <x>/PROGRESS.md"
bash "$S" --html "$tmp/a&b <x>/PROGRESS.md" > "$tmp/folder.html"
has '<h1>a&amp;b &lt;x&gt;</h1>' "$tmp/folder.html" "the folder name is escaped"
has 'Added &lt;u&gt;underline&lt;/u&gt; &amp; &quot;more&quot;' "$tmp/folder.html" "a changelog entry is escaped"
printf '# Progress Map\n\n- Plan: <b>.md, "q".md\n\n## Documented\n\n## Prospects\n' > "$tmp/a&b <x>/PROGRESS.md"
bash "$S" --html "$tmp/a&b <x>/PROGRESS.md" > "$tmp/looked.html"
has 'No plan found (looked for &lt;b&gt;.md, &quot;q&quot;.md).' "$tmp/looked.html" "the plan sources that were looked for are escaped"

# A map with format problems says so on the page, as the text does.
bash "$S" --html tests/fixtures/bad/PROGRESS.md > "$tmp/bad.html"
has 'format problems, so these numbers may be off: run progress.sh --check' "$tmp/bad.html" "a malformed map is flagged on the page"
if grep -q 'format problem' "$P"; then bad "a clean map is flagged"; else ok "a clean map is not flagged"; fi

# --json and --html are two outputs: asking for both is a usage error.
bash "$S" --json --html "$M" > "$tmp/both.txt" 2>&1; rc=$?
if [ "$rc" -eq 2 ] && grep -q 'cannot be combined' "$tmp/both.txt"; then ok "--json with --html is refused"; else bad "--json with --html (exit $rc)"; fi

# 8. A missing plan and a missing map are said in words.
mkdir "$tmp/empty"
bash "$S" --html "$tmp/empty/PROGRESS.md" > "$tmp/none.html"; rc=$?
if [ "$rc" -eq 0 ] && grep -q 'No plan found' "$tmp/none.html" && [ "$(grep -c 'Not analysed yet' "$tmp/none.html")" = 2 ]; then ok "an empty project says what is missing"; else bad "empty project page (exit $rc)"; fi

# 9. --check wins over --html, and the text output is untouched.
if [ "$(bash "$S" --check --html "$M")" = "$(bash "$S" --check "$M")" ]; then ok "--check ignores --html"; else bad "--check with --html differs"; fi
if [ "$(bash "$S" --ascii --items "$M")" = "$(cat tests/expected/sample-items.txt)" ]; then ok "the text output is unchanged"; else bad "the text output changed"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
