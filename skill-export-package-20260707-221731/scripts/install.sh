#!/usr/bin/env bash
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
pkg="$(cd "$here/.." && pwd)"
runtime="$pkg/runtime"; mkdir -p "$runtime"
dest="$runtime/installed"; mkdir -p "$dest"
report="$runtime/install-report.txt"
manifest="$pkg/manifest.tsv"

total=0; ok=0; fail=0
{
  echo "# install-report"
  echo "# package : $(basename "$pkg")"
  echo "# started : $(date -Iseconds)"
  echo "# target  : $dest"
  echo "# columns : STATUS<TAB>SKILL<TAB>FILES<TAB>SIZE<TAB>DEST"
  echo "#"
} > "$report"

while IFS=$'\t' read -r name src; do
  [[ -z "$name" ]] && continue
  total=$((total + 1))
  link="$dest/$name"
  if [[ -f "$src/SKILL.md" ]]; then
    rm -rf "$link"
    ln -sfn "$src" "$link"
    nf="$(find "$src" -type f 2>/dev/null | wc -l | tr -d ' ')"
    sz="$(du -sh "$src" 2>/dev/null | awk '{print $1}')"
    printf 'OK\t%s\t%s\t%s\t%s\n' "$name" "$nf" "$sz" "$link" >> "$report"
    ok=$((ok + 1))
  else
    printf 'MISSING\t%s\t0\t-\t%s\n' "$name" "$link" >> "$report"
    fail=$((fail + 1))
  fi
done < "$manifest"

{
  echo "#"
  printf '# total %d  ok %d  missing %d\n' "$total" "$ok" "$fail"
  printf '# finished %s\n' "$(date -Iseconds)"
  if [[ $fail -eq 0 ]]; then echo '# verdict PASS'; else echo '# verdict FAIL'; fi
} >> "$report"

[[ $fail -eq 0 ]]
