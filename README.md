# skill-export-package

Skill tooling: build and verify lightweight, manifest-based skill export packages.

## Contents

- `.trae/skills/skill-export-package/` — builder skill. Generates an export package from a source skills dir.
- `.trae/skills/package-run-verify/` — verifier skill. Runs a package's `scripts/run_all.sh` and checks its runtime artifacts.
- `skill-export-package-20260707-221731/` — example generated package (manifest + scripts + runtime).

## Usage

Build a package from a directory of skills:

```bash
bash .trae/skills/skill-export-package/build.sh <SRC_SKILLS_DIR> [PKG_DIR]
```

Run the package and verify its artifacts in one step:

```bash
bash .trae/skills/package-run-verify/verify.sh [PKG_DIR]
```

## Generated package layout

```
<PKG>/
├── manifest.tsv          # name<TAB>source_path
├── manifest.json         # portable metadata
├── README.md
├── scripts/
│   ├── run_all.sh        # entry point: install -> matrix -> LAST-RUN.md
│   ├── install.sh
│   └── matrix.sh
└── runtime/              # created at run time
    ├── LAST-RUN.md
    ├── install-report.txt
    └── SKILL-MATRIX.md
```

## License

MIT — see [LICENSE](LICENSE).
