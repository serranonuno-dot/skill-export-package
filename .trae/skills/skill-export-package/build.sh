#!/usr/bin/env bash
# Build a lightweight, manifest-based skill export package.
# Usage: build.sh <SRC_SKILLS_DIR> [PKG_DIR]
set -euo pipefail

SRC="${1:?usage: build.sh <SRC_SKILLS_DIR> [PKG_DIR]}"
SRC="$(cd "$SRC" && pwd)"

if [[ $# -ge 2 ]]; then
  mkdir -p "$2"
  PKG="$(cd "$2" && pwd)"
else
  PKG="$PWD/skill-export-package-$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$PKG"
  PKG="$(cd "$PKG" && pwd)"
fi

mkdir -p "$PKG/scripts"
: > "$PKG/manifest.tsv"
count=0

while IFS= read -r d; do
  name="$(basename "$d")"
  printf '%s\t%s\n' "$name" "$d" >> "$PKG/manifest.tsv"
  count=$((count + 1))
done < <(find "$SRC" -mindepth 1 -maxdepth 1 -type d -exec test -f '{}/SKILL.md' \; -print | sort)

# manifest.json (portable metadata)
{
  printf '{\n  "package": "%s",\n' "$(basename "$PKG")"
  printf '  "created": "%s",\n' "$(date -Iseconds)"
  printf '  "source": "%s",\n' "$SRC"
  printf '  "skills": %d,\n  "list": [' "$count"
  first=1
  while IFS=$'\t' read -r n _; do
    [[ -z "$n" ]] && continue
    [[ $first -eq 0 ]] && printf ', '
    printf '"%s"' "$n"
    first=0
  done < "$PKG/manifest.tsv"
  printf ']\n}\n'
} > "$PKG/manifest.json"

# ---- scripts/install.sh ----
cat > "$PKG/scripts/install.sh" <<'INSTALL_EOF'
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
INSTALL_EOF

# ---- scripts/matrix.sh ----
cat > "$PKG/scripts/matrix.sh" <<'MATRIX_EOF'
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
MATRIX_EOF

# ---- scripts/run_all.sh ----
cat > "$PKG/scripts/run_all.sh" <<'RUNALL_EOF'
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
RUNALL_EOF

# ---- README.md ----
cat > "$PKG/README.md" <<README_EOF
# $(basename "$PKG")

Manifest-based skill export package.

- Source: $SRC
- Skills: $count
- Built: $(date -Iseconds)

Run: \`bash scripts/run_all.sh\`
Produces: runtime/LAST-RUN.md, runtime/install-report.txt, runtime/SKILL-MATRIX.md
README_EOF

chmod +x "$PKG/scripts/"*.sh
echo "built: $PKG"
echo "skills: $count"
