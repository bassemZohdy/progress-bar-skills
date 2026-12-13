#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
command -v python3 >/dev/null || { echo "Package validation requires Python 3" >&2; exit 2; }
exec python3 -B tests/package.py
