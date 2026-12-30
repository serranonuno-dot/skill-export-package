#!/usr/bin/env bash
# Run a package's scripts/run_all.sh and summarize its runtime artifacts.
# Usage: verify.sh [PACKAGE_DIR]
# Output is deliberately tiny to keep agent token usage low.
set -uo pipefail

pkg="${1:-}"
if [[ -z "$pkg" ]]; then
  sh="$(find /workspace -maxdepth 4 -type f -name run_all.sh -print -quit 2>/dev/null)"
  [[ -n "$sh" ]] && pkg="$(dirname "$(dirname "$sh")")"
fi

if [[ -z "$pkg" || ! -f "$pkg/scripts/run_all.sh" ]]; then
  echo "RESULT: FAIL - package scripts/run_all.sh not found"
  exit 2
fi

echo "PKG=$pkg"
( cd "$pkg" && bash scripts/run_all.sh )
rc=$?
echo "RUN_EXIT=$rc"

rt="$pkg/runtime"
for f in LAST-RUN.md install-report.txt SKILL-MATRIX.md; do
  p="$rt/$f"
  if [[ -f "$p" ]]; then
    echo "OK $p ($(wc -l <"$p" 2>/dev/null) lines)"
    grep -Ei 'pass|fail|ok|error|success|sucesso|falha' "$p" 2>/dev/null | head -5
  else
    echo "MISSING $p"
  fi
done

if [[ $rc -eq 0 ]]; then
  echo "RESULT: SUCCESS (exit 0)"
else
  echo "RESULT: FAILURE (exit $rc)"
fi
