---
name: "skill-export-package"
description: "Builds a lightweight manifest-based skill export package (manifest + scripts/run_all.sh) from a skills dir. Invoke when an export/install package is missing and must be generated before it is run or verified."
---

# Skill Export Package (builder)

Generates a self-describing, **manifest-based** export package from a directory of skills.
The package is lightweight and fast: it does NOT copy skill bodies (which can be large) — it
records each skill's absolute source path and, at run time, links them into an `installed/`
target and reports status.

Companion skill: `package-run-verify` runs the generated package and checks its artifacts.

## Usage

```bash
bash .trae/skills/skill-export-package/build.sh <SRC_SKILLS_DIR> [PKG_DIR]
```

- `SRC_SKILLS_DIR`: directory whose immediate subdirs contain a `SKILL.md`.
- `PKG_DIR` (optional): output path; default `./skill-export-package-<YYYYMMDD-HHMMSS>`.

## Generated layout

```
<PKG_DIR>/
├── manifest.tsv        # name<TAB>source_path  (one line per skill)
├── manifest.json       # portable metadata (package, created, source, list)
├── README.md
├── scripts/
│   ├── run_all.sh      # entry point: install -> matrix -> LAST-RUN.md
│   ├── install.sh      # links skills into runtime/installed, writes install-report.txt
│   └── matrix.sh       # turns the report into SKILL-MATRIX.md
└── runtime/            # created at run time
    ├── LAST-RUN.md
    ├── install-report.txt
    └── SKILL-MATRIX.md
```

Run with `bash <PKG_DIR>/scripts/run_all.sh` (any CWD). Exit 0 = all skills resolved.

## Notes

- No heavy I/O: install uses symlinks (`ln -s`), so it is near-instant even for many skills.
- Skills without a `SKILL.md` are skipped at build time; missing sources at run time are reported.
- No third-party dependencies (uses find/du/tar basics only).
