---
name: "package-run-verify"
description: "Runs a package's scripts/run_all.sh and verifies its runtime artifacts (LAST-RUN.md, install-report.txt, SKILL-MATRIX.md). Reports pass/fail with absolute paths. Use to execute and verify an export/install package."
---

# Package Run & Verify

Execute a package's `scripts/run_all.sh` and verify its `runtime/` artifacts, then report
SUCCESS/FAILURE with absolute paths. Built for speed and minimal token use.

## Rules

- NEVER fabricate output. If the package/script is missing, stop and report the failure.
- Run the script, then read ONLY summaries of the artifacts — never `cat` full files.
- Always report absolute paths.

## Fast path (preferred, one command)

```bash
bash .trae/skills/package-run-verify/verify.sh [PACKAGE_DIR]
```

If `PACKAGE_DIR` is omitted, the helper auto-locates a `*/scripts/run_all.sh` under `/workspace`.
It prints the package path, the script exit code, one summary line per artifact, and a final verdict.

## Manual path (if the helper is unavailable)

1. Locate the package:
   ```bash
   pkg=$(dirname "$(dirname "$(find /workspace -maxdepth 4 -name run_all.sh -print -quit)")")
   [ -f "$pkg/scripts/run_all.sh" ] || { echo "RESULT: FAIL - run_all.sh not found"; }
   ```
2. Run it (capture exit code):
   ```bash
   ( cd "$pkg" && bash scripts/run_all.sh ); echo "RUN_EXIT=$?"
   ```
3. Verify artifacts with minimal output (existence + a few status lines):
   ```bash
   for f in LAST-RUN.md install-report.txt SKILL-MATRIX.md; do
     p="$pkg/runtime/$f"
     [ -f "$p" ] && { echo "OK $p"; grep -Ei 'pass|fail|ok|error|success|sucesso|falha' "$p" | head -5; } || echo "MISSING $p"
   done
   ```

## Reporting template

```
PKG=/workspace/<pkg>
RUN_EXIT=<code>
/workspace/<pkg>/runtime/LAST-RUN.md        -> <1-line verdict>
/workspace/<pkg>/runtime/install-report.txt -> <1-line verdict>
/workspace/<pkg>/runtime/SKILL-MATRIX.md    -> <1-line verdict>
RESULT: SUCCESS | FAILURE
```

## Token discipline

- One command block; no repeated reads of the same file.
- Max ~5 lines per artifact (`head`/`grep`), never the whole file.
- Report distances/paths, not file contents, unless asked to quote.
