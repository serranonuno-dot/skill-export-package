#!/usr/bin/env bash
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
pkg="$(cd "$here/.." && pwd)"
runtime="$pkg/runtime"
report="$runtime/install-report.txt"
out="$runtime/SKILL-MATRIX.md"
[[ -f "$report" ]] || { echo "install-report.txt missing"; exit 1; }

{
  echo "# SKILL-MATRIX"
  echo
  printf '_generated: %s_\n\n' "$(date -Iseconds)"
  echo "| Skill | Files | Size | Status |"
  echo "|-------|------:|-----:|:------:|"
} > "$out"

total=0; ok=0
while IFS=$'\t' read -r st name nf sz _; do
  [[ -z "$st" || "$st" == \#* ]] && continue
  total=$((total + 1))
  [[ "$st" == OK ]] && ok=$((ok + 1))
  printf '| %s | %s | %s | %s |\n' "$name" "$nf" "$sz" "$st" >> "$out"
done < "$report"

{
  echo
  printf '**Total: %d skills, %d installed (OK), %d missing**_\n' "$total" "$ok" "$((total - ok))"
} >> "$out"

[[ $total -gt 0 && $total -eq $ok ]]
