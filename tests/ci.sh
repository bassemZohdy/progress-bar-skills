#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash -n tests/ci.sh
python3 -B tests/controls.py
bash tests/run.sh --strict
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
git archive HEAD | tar -xf - -C "$tmp"
(cd "$tmp" && bash tests/run.sh --strict)
# Negative control against a disposable archive.
printf '\ninvalid\n' >> "$tmp/.claude-plugin/marketplace.json"
if (cd "$tmp" && bash tests/test-package.sh) >"$tmp/control.log" 2>&1; then
  echo "Invalid marketplace metadata passed" >&2
  exit 1
fi
grep -q JSONDecodeError "$tmp/control.log" || { cat "$tmp/control.log"; exit 1; }
echo 'Invalid metadata rejected'
