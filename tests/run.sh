#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
case "${1:-}" in
  ""|--strict) ;;
  *) echo "Usage: bash tests/run.sh [--strict]" >&2; exit 2 ;;
esac
bash -n tests/run.sh
bash -n tests/test-package.sh
bash tests/test-package.sh
python3 -B tests/regression.py
if [ "${1:-}" != --strict ] && command -v claude >/dev/null; then
  claude plugin validate plugin --strict
  claude plugin validate .claude-plugin/marketplace.json
else
  echo "SKIP optional Claude validation (offline mode or CLI absent)"
fi
echo "Required offline checks passed"
