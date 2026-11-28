#!/usr/bin/env bash
# FEAT-016, TASK-019: the packages. The plugin is the folder plugin/, which holds the one skill and
# a manifest per kind of agent, and nothing that runs; the tests live outside it. The manifests
# have to say the same thing:
#   plugin/.claude-plugin/plugin.json   Claude Code (with the icon beside it)
#   plugin/plugin.json                  the Agent Plugins format that Codex, Copilot and Cursor read
#   plugin/.codex-plugin/plugin.json    Codex, with what its plugin directory lists (interface)
# and three files at the root of the repository point at the folder:
#   .claude-plugin/marketplace.json     for Claude Code and the agents that read its format
#   .agents/plugins/marketplace.json    for Codex
#   .cursor-plugin/marketplace.json     for Cursor
# The first two manifests are read with sed, so each has one fixed shape, which is checked first:
# a brace line, one top-level field per line two blanks in, a brace line.
cd "$(dirname "$0")/.." || exit 2
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }
tmp="$(mktemp -d)" || exit 2
trap 'rm -rf "$tmp"' EXIT

P=plugin
C=$P/.claude-plugin/plugin.json; A=$P/plugin.json; X=$P/.codex-plugin/plugin.json
M=.claude-plugin/marketplace.json; MA=.agents/plugins/marketplace.json
K=$P/skills/progress/SKILL.md; I=$P/.claude-plugin/icon.png
# field <file> <name>   The string value of a top-level field.
field() { [ -f "$1" ] && tr -d '\r' < "$1" | sed -n 's/^  "'"$2"'": *"\(.*\)",\{0,1\}$/\1/p' | head -n 1; }
# keys <file>   The names of the top-level fields.
keys() { [ -f "$1" ] && tr -d '\r' < "$1" | sed -n 's/^  "\([^"]*\)":.*/\1/p'; }
# extra <file> <allowed name>...   The top-level fields that are not among the allowed ones.
extra() { local f="$1" k out=""; shift; for k in $(keys "$f"); do case " $* " in *" $k "*) ;; *) out="$out $k" ;; esac; done; echo "$out"; }
# shaped <file>   The shape field and keys rely on: "{", then lines of the form
#   "name": value   each with a comma but the last, then "}". Prints what is wrong, or nothing.
shaped() {
  [ -f "$1" ] || { echo "no file"; return; }
  tr -d '\r' < "$1" | awk '
    { line[NR] = $0 }
    END {
      if (line[1] != "{") print "line 1 is not {"
      if (line[NR] != "}") print "the last line is not }"
      for (i = 2; i < NR; i++) {
        if (line[i] !~ /^  "[^"]+": [^ ]/) print "line " i " is not a top-level field"
        else if (i < NR - 1 && line[i] !~ /,$/) print "line " i " lacks its comma"
        else if (i == NR - 1 && line[i] ~ /,$/) print "line " i " has a comma before }"
      }
    }' | head -n 3 | tr '\n' ';'
}
# json <jq filter> <file>   True when the file is JSON and the filter holds. Needs jq.
json() { jq -e "$1" "$2" >/dev/null 2>&1; }

# 1. What the plugin folder holds: Markdown, JSON and PNG files, and nothing that could run. Every
#    file is looked at, whatever its name: none starts with #!, a .png is a PNG, a .json is JSON.
if [ -d "$P" ]; then
  odd="$(cd "$P" && find . -type f ! -name '*.md' ! -name '*.json' ! -name '*.png' | tr '\n' ' ')"
  if [ -z "$odd" ]; then ok "plugin/ holds only Markdown, JSON and PNG files"; else bad "plugin/ holds other files: $odd"; fi
  # Its files are these seven and no other: a hook, a server or a setting would be a JSON file too.
  have="$(cd "$P" && find . -type f | sort | tr '\n' ' ')"
  want="./.claude-plugin/icon.png ./.claude-plugin/plugin.json ./.codex-plugin/plugin.json ./README.md ./assets/icon.png ./plugin.json ./skills/progress/SKILL.md "
  if [ "$have" = "$want" ]; then ok "plugin/ holds its seven files and no other"; else bad "plugin/ holds: $have"; fi
  (cd "$P" && find . -type f) > "$tmp/files.txt"
  run=""; notpng=""; notjson=""; parsed=0
  while IFS= read -r f; do
    if [ "$(head -c 5 "$P/$f" | tr -d '\0\357\273\277' | head -c 2)" = "#!" ]; then run="$run [$f]"; fi
    case "$f" in
      *.png) [ "$(od -An -tx1 -N16 "$P/$f" | tr -d ' \n')" = 89504e470d0a1a0a0000000d49484452 ] || notpng="$notpng [$f]" ;;
      *.json)
        if command -v jq >/dev/null 2>&1; then parsed=1; json 'type == "object"' "$P/$f" || notjson="$notjson [$f]"
        elif command -v node >/dev/null 2>&1; then parsed=1; node -e 'const v = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")); if (typeof v !== "object" || v === null || Array.isArray(v)) process.exit(1)' "$P/$f" >/dev/null 2>&1 || notjson="$notjson [$f]"
        fi ;;
    esac
  done < "$tmp/files.txt"
  if [ -z "$run" ]; then ok "no file of plugin/ starts with #!"; else bad "files that start with #!:$run"; fi
  if [ -z "$notpng" ]; then ok "every .png of plugin/ is a PNG"; else bad "not a PNG:$notpng"; fi
  if [ "$parsed" = 1 ]; then
    if [ -z "$notjson" ]; then ok "every .json of plugin/ is a JSON object"; else bad "not a JSON object:$notjson"; fi
  else echo "SKIP the .json files of plugin/ were not parsed (no jq and no node)"; fi
  inman="$(cd "$P/.claude-plugin" 2>/dev/null && find . -type f | sort | tr '\n' ' ')"
  if [ "$inman" = "./icon.png ./plugin.json " ]; then ok "plugin/.claude-plugin holds the manifest and the icon only"; else bad "plugin/.claude-plugin holds: $inman"; fi
  named="$(grep -iE '/(claude|claude\.local|agents)\.md$' "$tmp/files.txt" | tr '\n' ' ')"
  if [ -z "$named" ]; then ok "no CLAUDE.md or AGENTS.md in plugin/"; else bad "instruction files a plugin directory refuses: $named"; fi
else
  bad "there is no plugin/ folder"
fi
if [ ! -e skills ] && [ ! -e plugin.json ] && [ ! -e gemini-extension.json ] && [ ! -e .claude-plugin/plugin.json ]; then ok "no manifest and no skill is left at the root"; else bad "a manifest or skills/ is still at the root of the repository"; fi

# 2. The two manifests this test reads line by line have their shape.
for f in "$C" "$A"; do
  w="$(shaped "$f")"
  if [ -z "$w" ]; then ok "$f has one top-level field per line"; else bad "$f: $w"; fi
done

# 3. They agree. The Agent Plugins manifest is the Claude manifest plus the schema line, so no
#    field can drift; the Codex manifest has the same name, version, description and repository.
n="$(field "$C" name)"; v="$(field "$C" version)"; d="$(field "$C" description)"
# Three fields are for the plugin directory of Claude alone and stand only in its manifest.
own='^  "(displayName|supportUrl|privacyPolicyUrl)": "[^"]*",?$'
if [ -f "$A" ] && [ -f "$C" ] && tr -d '\r' < "$A" | grep -v '^  "\$schema": ' | cmp -s - <(tr -d '\r' < "$C" | grep -vE "$own"); then ok "plugin.json is .claude-plugin/plugin.json plus the schema line, without the three fields of the Claude directory"
else bad "plugin.json and .claude-plugin/plugin.json differ in more than the schema line and the three fields of the Claude directory"; fi
# TASK-020: what the directory lists, and a privacy policy at the address the manifests name.
pp="$(field "$C" privacyPolicyUrl)"
if [ -n "$(field "$C" displayName)" ] && [ "$(field "$C" supportUrl)" = "$(field "$C" repository)/issues" ] && [ "$pp" = "$(field "$C" repository)/blob/main/PRIVACY.md" ]; then ok "the Claude manifest has a display name, a support link and a privacy policy link"; else bad "the Claude manifest lacks displayName, supportUrl or privacyPolicyUrl, or they point elsewhere"; fi
# The name of the file is compared letter for letter: an address on GitHub minds the case.
if ls | grep -qx 'PRIVACY\.md' && grep -q '^# Privacy policy' PRIVACY.md && grep -q '^Last updated 20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]\.' PRIVACY.md && grep -q 'PROGRESS\.md' PRIVACY.md && grep -q '^## What the plugin collects' PRIVACY.md; then ok "PRIVACY.md is there, with its date and what the plugin collects and writes"; else bad "PRIVACY.md is missing, misnamed, or lacks its date or what the plugin collects and writes"; fi
if command -v jq >/dev/null 2>&1; then
  if [ "$(jq -r '.interface.displayName' "$X" 2>/dev/null)" = "$(field "$C" displayName)" ]; then ok "the display name is the same for Claude and for Codex"; else bad "the display names of the Claude and the Codex manifest differ"; fi
else echo "SKIP the display name of the Codex manifest was not read (no jq)"; fi
# Every field of the Claude manifest stands in the Codex manifest, line for line.
drift="$(tr -d '\r' < "$C" | sed 's/,$//' | grep "^  \"" | grep -vE "$own" | while IFS= read -r l; do tr -d '\r' < "$X" | sed 's/,$//' | grep -qxF -- "$l" || printf '%s;' "$(printf '%s' "$l" | cut -c1-40)"; done)"
if [ -n "$n" ] && [ -n "$v" ] && [ -n "$d" ] && [ -f "$X" ] && [ -z "$drift" ]; then ok "the Codex manifest holds every field of the Claude manifest, unchanged ($n $v)"
else bad "the Codex manifest differs from the Claude manifest in: $drift"; fi
if printf '%s' "$n" | grep -qE '^[a-z0-9]+(-[a-z0-9]+)*$'; then ok "the name is lower case with dashes"; else bad "the name is not lower case with dashes: $n"; fi

# 4. The Agent Plugins manifest: the schema line, no field outside its closed list, and an author
#    of the form the format allows (name, then email or url, all strings).
schema='https://agent-plugins.org/schemas/1.0.0/plugin.schema.json'
if [ "$(field "$A" '\$schema')" = "$schema" ]; then ok "plugin.json names the Agent Plugins 1.0.0 schema"; else bad "plugin.json does not name the schema $schema"; fi
x="$(extra "$A" '$schema' name version description author homepage repository license keywords extensions)"
if [ -f "$A" ] && [ -z "$x" ]; then ok "plugin.json holds only fields of the Agent Plugins format"; else bad "plugin.json holds fields outside the format:$x"; fi
if tr -d '\r' < "$A" | grep -qE '^  "author": \{ "name": "[^"]+"(, "(email|url)": "[^"]+")* \},?$'; then ok "the author is a name with an address"; else bad "the author line of plugin.json is not { \"name\": ..., \"url\": ... }"; fi
if tr -d '\r' < "$A" | grep -qE '^  "keywords": \["[a-z0-9-]+"(, "[a-z0-9-]+")*\],?$'; then ok "the keywords are a list of words"; else bad "the keywords line of plugin.json is not a list of words"; fi

# 5. The Codex manifest says where its skills are and what a plugin directory lists, and the two
#    icons it names are the icon of the plugin.
if command -v jq >/dev/null 2>&1; then
  if jq -e --arg repo "$(field "$C" repository)" '.skills == "./skills/" and (.interface | (.displayName | length > 0) and (.shortDescription | length > 0) and (.longDescription | length > 0) and (.developerName | length > 0) and (.category | length > 0) and (.capabilities | type == "array" and length > 0) and (.websiteURL == $repo) and (.supportURL == $repo + "/issues") and (.defaultPrompt | type == "array" and length > 0) and (.privacyPolicyURL == $repo + "/blob/main/PRIVACY.md") and .composerIcon == "./assets/icon.png" and .logo == "./assets/icon.png")' "$X" >/dev/null 2>&1; then ok "the Codex manifest has its skills folder and a whole interface"; else bad "the Codex manifest lacks skills or a field of its interface"; fi
else echo "SKIP the interface of the Codex manifest was not read (no jq)"; fi
if [ -f "$P/assets/icon.png" ] && cmp -s "$P/assets/icon.png" "$I"; then ok "plugin/assets/icon.png is the icon of the plugin"; else bad "plugin/assets/icon.png is missing or is not the icon"; fi

# 6. Where the project lives, and the licence.
repo="$(field "$C" repository)"
slug="$(printf '%s' "$repo" | sed -n 's#^https://github\.com/\([^/]*/[^/]*\)$#\1#p')"
if [ -n "$slug" ]; then ok "the manifests name the repository ($slug)"; else bad "the repository is missing or is not a GitHub address: $repo"; fi
case "$(field "$C" homepage)" in https://*) ok "the manifests name the homepage" ;; *) bad "the homepage is missing" ;; esac
if [ -f LICENSE ] && [ "$(field "$C" license)" = MIT ] && grep -q 'MIT License' LICENSE; then ok "the licence is MIT in the manifests and in LICENSE"; else bad "the licence of the manifests and LICENSE differ"; fi

# 7. The two marketplace files point at the folder, under the name of the plugin. The version is
#    said once for Claude Code: in plugin.json, not in the marketplace entry as well.
mn="$(field "$M" name)"
entry="$(tr -d '\r' < "$M" | awk '/"name": "/ { nm = $0 } /"source": "/ { print nm " " $0 }' | tr -s ' ')"
if [ -n "$mn" ] && [ "$(printf '%s\n' "$entry" | grep -c .)" -eq 1 ] && printf '%s\n' "$entry" | grep -q "\"name\": \"$n\", \"source\": \"\./plugin\"" && ! tr -d '\r' < "$M" | grep -q '"version"'; then ok "the marketplace ($mn) lists $n at ./plugin and does not repeat the version"; else bad "the marketplace file does not list $n at ./plugin, or sets a version beside plugin.json"; fi
if command -v jq >/dev/null 2>&1; then
  if jq -e --arg n "$n" --arg m "$mn" '.name == $m and (.plugins | length == 1) and .plugins[0].name == $n and .plugins[0].source.source == "local" and .plugins[0].source.path == "./plugin"' "$MA" >/dev/null 2>&1; then ok "the Codex marketplace file lists $n at ./plugin"; else bad "the Codex marketplace file does not list $n at ./plugin"; fi
else echo "SKIP the Codex marketplace file was not read (no jq)"; fi
# TASK-024: Cursor reads .cursor-plugin/marketplace.json at the root of the repository for a plugin
# in a folder; the plugin itself it reads from the Agent Plugins manifest plugin/plugin.json.
MC=.cursor-plugin/marketplace.json
if command -v jq >/dev/null 2>&1; then
  if [ -f "$MC" ] && jq -e --arg n "$n" --arg d "$(field "$C" description)" '.name == $n and (.owner.name | length > 0) and (.plugins | length == 1) and .plugins[0].name == $n and .plugins[0].source == "plugin" and .plugins[0].description == $d' "$MC" >/dev/null 2>&1; then ok "the Cursor marketplace file lists $n in the folder plugin, with the description of the manifests"; else bad "the Cursor marketplace file is missing or does not list $n in the folder plugin"; fi
else echo "SKIP the Cursor marketplace file was not read (no jq)"; fi

# 8. The skill keeps to the Agent Skills specification, so that an agent which checks it loads it:
#    only the six fields of the specification, each a plain value on its line (a quoted one under
#    metadata), the name of its folder, a description and a compatibility line that fit.
front() { tr -d '\r' < "$K" | awk 'NR == 1 && $0 == "---" { on = 1; next } on && $0 == "---" { exit } on { print }'; }
x="$(front | awk '
  /^(name|description|license|compatibility|allowed-tools): [^ ]/ { m = 0; val = $0; sub(/^[a-z-]+: /, "", val)
    if (val ~ /: / || val ~ / #/ || val ~ /^[]["{}*&!|>%@`\047,]/) print "a value that YAML would not read as plain text: " $0
    next }
  /^metadata:$/ { m = 1; next }
  m && /^  [a-z][a-z0-9-]*: "[^"]*"$/ { next }
  { print "not a field of the specification: " $0 }' | head -n 2 | tr '\n' ';')"
if [ -f "$K" ] && [ -z "$x" ]; then ok "the frontmatter holds only fields of the Agent Skills specification"; else bad "frontmatter: $x"; fi
sn="$(front | sed -n 's/^name: *//p')"
if [ "$sn" = "$(basename "$(dirname "$K")")" ] && [ "${#sn}" -le 64 ] && printf '%s' "$sn" | grep -qE '^[a-z0-9]+(-[a-z0-9]+)*$'; then ok "the skill has the name of its folder ($sn)"; else bad "the skill name is not the name of its folder: $sn"; fi
dl="$(front | sed -n 's/^description: *//p' | LC_ALL=C awk '{ print length($0) }')"
if [ -n "$dl" ] && [ "$dl" -ge 1 ] && [ "$dl" -le 1024 ]; then ok "the description fits the specification ($dl of 1024 bytes)"; else bad "the description is missing or longer than 1024 bytes: $dl"; fi
cl="$(front | sed -n 's/^compatibility: *//p' | LC_ALL=C awk '{ print length($0) }')"
if [ -n "$cl" ] && [ "$cl" -ge 1 ] && [ "$cl" -le 500 ]; then ok "the compatibility line says what the skill needs ($cl of 500 bytes)"; else bad "the compatibility line is missing, empty or longer than 500 bytes"; fi
others="$(find "$P/skills" -name SKILL.md 2>/dev/null | grep -v "^$K\$" | tr '\n' ' ')"
if [ -z "$others" ]; then ok "plugin/skills holds this one skill"; else bad "more than one SKILL.md: $others"; fi

# 9. The icon of the plugin directory: a PNG (signature and header chunk), square, 512 to 2048 px,
#    under 2 MB.
if [ -f "$I" ] && [ "$(od -An -tx1 -N16 "$I" | tr -d ' \n')" = 89504e470d0a1a0a0000000d49484452 ]; then
  set -- $(od -An -tu1 -j16 -N8 "$I")
  w=$(( $1 * 16777216 + $2 * 65536 + $3 * 256 + $4 )); h=$(( $5 * 16777216 + $6 * 65536 + $7 * 256 + $8 ))
  size="$(wc -c < "$I" | tr -d ' ')"
  if [ "$w" -eq "$h" ] && [ "$w" -ge 512 ] && [ "$w" -le 2048 ] && [ "$size" -lt 2000000 ]; then ok "the icon is a square PNG (${w}x${h}, $size bytes)"; else bad "the icon is ${w}x${h}, $size bytes"; fi
else bad "no PNG at $I"; fi

# 10. The README gives each agent its install command, as a command (between code marks), with
#     the repository, the plugin name and the marketplace name of the manifests. The plugin folder
#     has a README of its own with the first of them and no command that fetches and runs.
for line in "/plugin install $n --marketplace $slug" \
            "/plugin install $n@$mn" \
            "codex plugin marketplace add $slug" \
            "codex plugin add $n@$mn" \
            "copilot plugin marketplace add $slug" \
            "copilot plugin install $n@$mn" \
            "npx skills add $slug"; do
  if [ -n "$slug" ] && [ -n "$mn" ] && tr -d '\r' < README.md | grep -qF -- "\`$line\`"; then ok "README: $line"; else bad "the README lacks the command: $line"; fi
done
miss=""; for line in "/plugin install $n --marketplace $slug" "codex plugin marketplace add $slug" "codex plugin add $n@$mn"; do
  [ -f "$P/README.md" ] && tr -d '\r' < "$P/README.md" | grep -qF -- "\`$line\`" || miss="$miss [$line]"
done
if [ -z "$miss" ]; then ok "plugin/README.md has the install commands"; else bad "plugin/README.md is missing or lacks:$miss"; fi
# No path in the README still points at the skill where it was before, at the root.
if tr -d '\r' < README.md | grep -qE '(^|[^/])skills/progress'; then bad "the README names skills/progress without plugin/ before it"; else ok "the README names the skill inside plugin/"; fi
if [ -f "$P/README.md" ] && tr -d '\r' < "$P/README.md" | grep -qE 'curl|wget|git clone|\| *(ba)?sh|&&'; then bad "plugin/README.md holds a command that fetches or chains"; else ok "plugin/README.md holds no command that fetches and runs"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
