#!/usr/bin/env bash
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
pkg="$(cd "$here/.." && pwd)"
runtime="$pkg/runtime"; mkdir -p "$runtime"
start="$(date -Iseconds)"

bash "$here/install.sh" >"$runtime/install.log" 2>&1; irc=$?
bash "$here/matrix.sh"  >"$runtime/matrix.log"  2>&1; mrc=$?
end="$(date -Iseconds)"

skills="$(wc -l < "$pkg/manifest.tsv" | tr -d ' ')"
if [[ $irc -eq 0 && $mrc -eq 0 ]]; then verdict=PASS; rc=0; else verdict=FAIL; rc=1; fi

{
  echo "# LAST-RUN"
  echo
  echo "- package: $(basename "$pkg")"
  echo "- started: $start"
  echo "- finished: $end"
  echo "- skills: $skills"
  echo "- install_exit: $irc"
  echo "- matrix_exit: $mrc"
  echo "- verdict: $verdict"
  echo
  echo "Artifacts: install-report.txt, SKILL-MATRIX.md, install.log, matrix.log"
} > "$runtime/LAST-RUN.md"

echo "run_all: $verdict (install=$irc matrix=$mrc skills=$skills)"
exit $rc
