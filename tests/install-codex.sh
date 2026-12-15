#!/usr/bin/env bash
# Optional local lifecycle verification. Requires a Git checkout with v0.4.0.
set -euo pipefail
cd "$(dirname "$0")/.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export HOME="$work/home" CODEX_HOME="$work/home/.codex"
mkdir -p "$CODEX_HOME"
name=progress-bar-skills
selector="$name@$name"
cache="$CODEX_HOME/plugins/cache/$name/$name"
version="$(python3 -c 'import json;print(json.load(open("plugins/progress-bar-skills/plugin.json"))["version"])')"
codex --version
for scenario in fresh upgrade; do
  export CODEX_HOME="$HOME/$scenario"
  mkdir -p "$CODEX_HOME"
  cache="$CODEX_HOME/plugins/cache/$name/$name"
  market="$work/$scenario"
  mkdir "$market"
  if [[ "$scenario" == upgrade ]]; then
    git archive v0.4.0 | tar -x -C "$market"
    codex plugin marketplace add "$market" --json
    codex plugin add "$selector" --json
    diff -qr "$market/plugin" "$cache/0.4.0"
    mv "$market" "$work/previous"
    mkdir "$market"
  fi
  git archive HEAD | tar -x -C "$market"
  if [[ "$scenario" == fresh ]]; then
    codex plugin marketplace add "$market" --json
  fi
  codex plugin add "$selector" --json
  diff -qr "$market/plugin" "$cache/$version"
  diff -qr plugin "$cache/$version"
  codex plugin remove "$selector"
  test ! -e "$cache/$version"
  echo "$scenario and removal passed for $version"
done
