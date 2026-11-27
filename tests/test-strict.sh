#!/usr/bin/env bash
# FEAT-006: progress.sh --check --strict fails on a warning as it does on a failure, so a CI step can
# stop on stale evidence (W1), a plan reference that leads nowhere (W2), a planned item whose plan
# item is finished (W3) or a missing plan source (W4).
cd "$(dirname "$0")/.." || exit 2
S=plugin/skills/progress/scripts/progress.sh
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# run <name> <expected exit> <args...>: the output lands in $out.
run() {
  local name="$1" want="$2"; shift 2
  out="$(bash "$S" "$@" 2>&1)"; rc=$?
  if [ "$rc" -eq "$want" ]; then ok "$name: exit $rc"; else bad "$name: exit $rc, expected $want"; printf '%s\n' "$out"; fi
}
says() { if printf '%s\n' "$out" | grep -qE -- "$1"; then ok "$2"; else bad "$2"; printf '%s\n' "$out"; fi; }

# A map that is valid but stale: one warning of each kind, no failure.
mkdir "$tmp/warn"
printf '# Plan\n\n- [x] **FEAT-001** Login\n- [ ] **FEAT-002** Logout\n' > "$tmp/warn/TODO.md"
cat > "$tmp/warn/PROGRESS.md" <<'EOF'
# Progress Map

- Plan: TODO.md, GONE.md

## Documented

- [x] **DOC-001** · M · Built, but the evidence file is gone
  - Source: TODO.md · Evidence: src/removed.js
- [>] **DOC-002** · M · Planned by an item that does not exist
  - Source: TODO.md · Plan: FEAT-099
- [>] **DOC-003** · M · Planned by an item that is finished
  - Source: TODO.md · Plan: FEAT-001

## Prospects
EOF
W="$tmp/warn/PROGRESS.md"

# 1. Without --strict the warnings are printed and the check passes.
run "warnings without --strict" 0 --check "$W"
says '^WARN W1: DOC-001' "W1 is reported"
says '^WARN W2: DOC-002' "W2 is reported"
says '^WARN W3: DOC-003' "W3 is reported"
says '^WARN W4: .*GONE.md' "W4 is reported"
says '^check: ok ' "the summary says ok"

# 2. With --strict the same map fails, says why, and still prints every warning.
run "warnings with --strict" 1 --check --strict "$W"
says '^check: failed \(strict: 4 warnings' "the summary counts the warnings"
if [ "$(printf '%s\n' "$out" | grep -c '^WARN ')" = 4 ]; then ok "all four warnings are still printed"; else bad "warnings printed under --strict"; printf '%s\n' "$out"; fi
run "the order of the flags does not matter" 1 --strict --check "$W"

# 3. One warning is enough, of either origin (awk for W2 and W3, the shell for W1 and W4).
sed -e 's/, GONE.md//' -e 's|src/removed.js|TODO.md|' -e 's/FEAT-099/FEAT-002/' "$W" > "$tmp/warn/one.md"
run "a single W3 fails under --strict" 1 --check --strict "$tmp/warn/one.md"
says '^WARN W3: DOC-003' "that warning is the W3"
says '^check: failed \(strict: 1 warning;' "one warning is counted in the singular"
sed -e 's/, GONE.md//' -e 's/FEAT-099/FEAT-002/' -e 's/Plan: FEAT-001/Plan: FEAT-002/' "$W" > "$tmp/warn/w1.md"
run "a single W1 fails under --strict" 1 --check --strict "$tmp/warn/w1.md"
says '^WARN W1: DOC-001' "that warning is the W1"
says '^check: failed \(strict: 1 warning;' "and it is the only reason the check fails"

# 4. A clean map passes with --strict, and a real failure still fails as before.
run "a clean map with --strict" 0 --check --strict tests/fixtures/sample/PROGRESS.md
says '^check: ok ' "a clean map says ok"
run "a failure without --strict" 1 --check tests/fixtures/bad/PROGRESS.md
run "a failure with --strict" 1 --check --strict tests/fixtures/bad/PROGRESS.md
says '^check: failed \(' "a failure is not reported as a strict warning"
if printf '%s\n' "$out" | grep -q '^check: failed (strict'; then bad "a FAIL is labelled strict"; else ok "the strict label is only for warnings"; fi

# 5. Without --check the flag changes nothing: the bars print and the exit code is 0.
run "--strict without --check" 0 --strict --ascii "$W"
if [ "$out" = "$(bash "$S" --ascii "$W")" ]; then ok "--strict alone prints the same bars"; else bad "--strict alone changed the bars"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
