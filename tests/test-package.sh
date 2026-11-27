#!/usr/bin/env bash
# FEAT-016: the packages. One skill folder (skills/progress) is offered to several agents through
# three small manifests at the root of the repository, which have to say the same thing:
#   .claude-plugin/plugin.json   Claude Code (with .claude-plugin/marketplace.json and the icon)
#   plugin.json                  the Agent Plugins format that Codex, Copilot and Cursor read
#   gemini-extension.json        a Gemini CLI extension
# The manifests are read with sed, so each has one fixed shape, which is checked first: a brace
# line, one top-level field per line two blanks in, a brace line.
cd "$(dirname "$0")/.." || exit 2
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }

C=.claude-plugin/plugin.json; A=plugin.json; G=gemini-extension.json; M=.claude-plugin/marketplace.json
K=skills/progress/SKILL.md; I=.claude-plugin/icon.png
# field <file> <name>   The string value of a top-level field.
field() { [ -f "$1" ] && tr -d '\r' < "$1" | sed -n 's/^  "'"$2"'": *"\(.*\)",\{0,1\}$/\1/p' | head -n 1; }
# keys <file>   The names of the top-level fields.
keys() { [ -f "$1" ] && tr -d '\r' < "$1" | sed -n 's/^  "\([^"]*\)":.*/\1/p'; }
# extra <file> <allowed name>...   The top-level fields that are not among the allowed ones.
extra() { local f="$1" k out=""; shift; for k in $(keys "$f"); do case " $* " in *" $k "*) ;; *) out="$out $k" ;; esac; done; echo "$out"; }
# shaped <file>   The shape the functions above rely on: "{", then lines of the form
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

# 1. The three manifests are there, in the shape this test reads, and they are JSON.
for f in "$C" "$A" "$G"; do
  w="$(shaped "$f")"
  if [ -z "$w" ]; then ok "$f has one top-level field per line"; else bad "$f: $w"; fi
done
if command -v jq >/dev/null 2>&1; then
  w=""; for f in "$C" "$A" "$G" "$M"; do jq -e 'type == "object"' "$f" >/dev/null 2>&1 || w="$w $f"; done
  if [ -z "$w" ]; then ok "the manifests are JSON objects (jq)"; else bad "not a JSON object:$w"; fi
elif command -v node >/dev/null 2>&1; then
  w=""; for f in "$C" "$A" "$G" "$M"; do node -e 'const v = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")); if (typeof v !== "object" || v === null || Array.isArray(v)) process.exit(1)' "$f" >/dev/null 2>&1 || w="$w $f"; done
  if [ -z "$w" ]; then ok "the manifests are JSON objects (node)"; else bad "not a JSON object:$w"; fi
else echo "SKIP the manifests were not parsed as JSON (no jq and no node)"; fi

# 2. They agree. The two plugin manifests are the same file but for the schema line, so no field
#    can drift; the Gemini manifest has the same name, version and description.
n="$(field "$C" name)"; v="$(field "$C" version)"; d="$(field "$C" description)"
if [ -f "$A" ] && [ -f "$C" ] && tr -d '\r' < "$A" | grep -v '^  "\$schema": ' | cmp -s - <(tr -d '\r' < "$C"); then ok "plugin.json is .claude-plugin/plugin.json plus the schema line"
else bad "plugin.json and .claude-plugin/plugin.json differ in more than the schema line"; fi
if [ -n "$n" ] && [ -n "$v" ] && [ -n "$d" ] && [ "$(field "$G" name)" = "$n" ] && [ "$(field "$G" version)" = "$v" ] && [ "$(field "$G" description)" = "$d" ]; then ok "the Gemini manifest has the same name, version and description ($n $v)"
else bad "the Gemini manifest differs in name, version or description"; fi
sv="$(bash skills/progress/scripts/progress.sh --version | sed 's/^progress.sh //')"
if [ "$sv" = "$v" ]; then ok "the version is the version of the scripts"; else bad "the scripts say $sv, the manifests $v"; fi
if printf '%s' "$n" | grep -qE '^[a-z0-9]+(-[a-z0-9]+)*$'; then ok "the name is lower case with dashes"; else bad "the name is not lower case with dashes: $n"; fi

# 3. The Agent Plugins manifest: the schema line, no field outside its closed list, and an author
#    of the form the format allows (name, then email or url, all strings).
schema='https://agent-plugins.org/schemas/1.0.0/plugin.schema.json'
if [ "$(field "$A" '\$schema')" = "$schema" ]; then ok "plugin.json names the Agent Plugins 1.0.0 schema"; else bad "plugin.json does not name the schema $schema"; fi
x="$(extra "$A" '$schema' name version description author homepage repository license keywords extensions)"
if [ -f "$A" ] && [ -z "$x" ]; then ok "plugin.json holds only fields of the Agent Plugins format"; else bad "plugin.json holds fields outside the format:$x"; fi
if tr -d '\r' < "$A" | grep -qE '^  "author": \{ "name": "[^"]+"(, "(email|url)": "[^"]+")* \},?$'; then ok "the author is a name with an address"; else bad "the author line of plugin.json is not { \"name\": ..., \"url\": ... }"; fi
if tr -d '\r' < "$A" | grep -qE '^  "keywords": \["[a-z0-9-]+"(, "[a-z0-9-]+")*\],?$'; then ok "the keywords are a list of words"; else bad "the keywords line of plugin.json is not a list of words"; fi
x="$(extra "$G" name version description contextFileName mcpServers excludeTools settings plan migratedTo)"
if [ -f "$G" ] && [ -z "$x" ]; then ok "gemini-extension.json holds only fields of a Gemini CLI extension"; else bad "gemini-extension.json holds other fields:$x"; fi

# 4. Where the project lives, and the licence.
repo="$(field "$C" repository)"
slug="$(printf '%s' "$repo" | sed -n 's#^https://github\.com/\([^/]*/[^/]*\)$#\1#p')"
if [ -n "$slug" ]; then ok "the manifests name the repository ($slug)"; else bad "the repository is missing or is not a GitHub address: $repo"; fi
case "$(field "$C" homepage)" in https://*) ok "the manifests name the homepage" ;; *) bad "the homepage is missing" ;; esac
if [ -f LICENSE ] && [ "$(field "$C" license)" = MIT ] && grep -q 'MIT License' LICENSE; then ok "the licence is MIT in the manifests and in LICENSE"; else bad "the licence of the manifests and LICENSE differ"; fi
# The version is said once for Claude Code: in plugin.json, not in the marketplace entry as well.
mn="$(field "$M" name)"
if [ -n "$mn" ] && ! tr -d '\r' < "$M" | grep -q '"version"'; then ok "the marketplace ($mn) does not repeat the version"; else bad "the marketplace file has no name or sets a version beside plugin.json"; fi

# 5. The skill keeps to the Agent Skills specification, so that an agent which checks it loads it:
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
if [ -z "$x" ]; then ok "the frontmatter holds only fields of the Agent Skills specification"; else bad "frontmatter: $x"; fi
sn="$(front | sed -n 's/^name: *//p')"
if [ "$sn" = "$(basename "$(dirname "$K")")" ] && [ "${#sn}" -le 64 ] && printf '%s' "$sn" | grep -qE '^[a-z0-9]+(-[a-z0-9]+)*$'; then ok "the skill has the name of its folder ($sn)"; else bad "the skill name is not the name of its folder: $sn"; fi
dl="$(front | sed -n 's/^description: *//p' | LC_ALL=C awk '{ print length($0) }')"
if [ -n "$dl" ] && [ "$dl" -ge 1 ] && [ "$dl" -le 1024 ]; then ok "the description fits the specification ($dl of 1024 bytes)"; else bad "the description is missing or longer than 1024 bytes: $dl"; fi
cl="$(front | sed -n 's/^compatibility: *//p' | LC_ALL=C awk '{ print length($0) }')"
if [ -n "$cl" ] && [ "$cl" -ge 1 ] && [ "$cl" -le 500 ]; then ok "the compatibility line says what the skill needs ($cl of 500 bytes)"; else bad "the compatibility line is missing, empty or longer than 500 bytes"; fi
others="$(find skills -name SKILL.md | grep -v "^$K\$" | tr '\n' ' ')"
if [ -z "$others" ]; then ok "skills/ holds this one skill"; else bad "more than one SKILL.md: $others"; fi

# 6. The icon of the plugin directory: a PNG (signature and header chunk), square, 512 to 2048 px,
#    under 2 MB.
if [ -f "$I" ] && [ "$(od -An -tx1 -N16 "$I" | tr -d ' \n')" = 89504e470d0a1a0a0000000d49484452 ]; then
  set -- $(od -An -tu1 -j16 -N8 "$I")
  w=$(( $1 * 16777216 + $2 * 65536 + $3 * 256 + $4 )); h=$(( $5 * 16777216 + $6 * 65536 + $7 * 256 + $8 ))
  size="$(wc -c < "$I" | tr -d ' ')"
  if [ "$w" -eq "$h" ] && [ "$w" -ge 512 ] && [ "$w" -le 2048 ] && [ "$size" -lt 2000000 ]; then ok "the icon is a square PNG (${w}x${h}, $size bytes)"; else bad "the icon is ${w}x${h}, $size bytes"; fi
else bad "no PNG at $I"; fi

# 7. The README gives each agent its install command, as a command (between code marks), with the
#    repository, the plugin name and the marketplace name of the manifests.
for line in "/plugin install $n --marketplace $slug" \
            "/plugin install $n@$mn" \
            "codex plugin marketplace add $slug" \
            "codex plugin add $n@$mn" \
            "gemini extensions install $repo" \
            "copilot plugin install $slug" \
            "npx skills add $slug" \
            "gh skill install $slug $sn"; do
  if [ -n "$slug" ] && [ -n "$mn" ] && tr -d '\r' < README.md | grep -qF -- "\`$line\`"; then ok "README: $line"; else bad "the README lacks the command: $line"; fi
done

# 8. The Gemini CLI, when it is installed and knows the command, accepts the repository as an
#    extension.
if command -v gemini >/dev/null 2>&1 && gemini extensions --help 2>&1 | grep -q 'extensions validate'; then
  if gemini extensions validate . > /dev/null 2>&1; then ok "gemini extensions validate accepts the repository"; else bad "gemini extensions validate refuses the repository"; fi
else echo "SKIP gemini extensions validate (no gemini CLI, or one without that command)"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
