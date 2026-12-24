# Overview — `atome-results`

**`atome-results`** hosts reactor studies, cross-hardware benchmarks, visual guides, and Typst reports for [`atome-project`](https://github.com/atome-project).

---

## Directory Structure

```text
.
├── .cargo/config.toml.example            # Portable sibling-checkout patch template (pre-publish)
├── .clippy.toml                          # Clippy thresholds & test-allowance rules
├── .github/workflows/ci.yml              # CI (Typst PDFs, multi-OS Rust, hygiene, MSRV 1.89)
├── CHANGELOG.md                          # Release history and version map (0.1.0 to 1.0.0)
├── Cargo.toml                            # Root workspace (runners/sfr-bench, studies/sfr/superphenix/model)
├── LICENSE                               # MIT License (scripts and runner code)
├── Makefile                              # fmt-check, clippy, test, docs, GPU/Colab runners
├── README.md                             # Landing page, domain folder table, and quick start
├── deny.toml                             # cargo-deny policy (licenses, advisories, bans)
├── rustfmt.toml                          # 90-column formatting policy
├── benchmarks/
│   ├── main_benchmarks.typ               # ATOME-BENCH-01 hardware scaling report
│   └── results_gpu/                      # Per-GPU slots (l4/, a100/, g4/, h100/) + subchannel_zoom/
├── doc/
│   ├── DONE-MILESTONES.md                # Completed studies (M0–M9, M10 partial, M15)
│   ├── LICENSE                           # CC-BY 4.0 License (docs, figures, reports)
│   ├── OVERVIEW.md                       # This document
│   ├── ROADMAP-VALIDATION-THRESHOLDS.md  # APOLLO3-anchored numeric pass/fail gates
│   └── ROADMAP.md                        # Upcoming studies (M20–M35)
├── guide/main_guide.typ                  # ATOME-GUIDE-01 novice visual guide
├── runners/
│   └── sfr-bench/                        # Superphénix / Phénix / OECD-NEA SFR benchmark CLI (atome-sfr-bench)
├── scripts/                              # Colab/VPS runners, prune_results.sh, style & scorecard checks
├── studies/
│   ├── README.md                         # studies/<family>/<name>/ nomenclature & roadmap
│   └── sfr/
│       └── superphenix/
│           ├── README.md                 # Superphénix folder guide
│           ├── core_map/superphenix_919.json # Canonical 919-assembly core map
│           ├── model/                    # Runnable Rust model consuming atome-sdk (features = ["sfr"])
│           ├── report/main_results.typ   # ATOME-REPORT-01 monograph
│           └── results/                  # Domain-named CPU CSV/SVG artifacts
└── templates/                            # Shared Typst common/, assets/, and references.yml
```

---

## How It Connects

```text
atome-ndgen (HDF5 bundle) + atome-nuclear (atome-sdk atop atome-core) ──▶ atome-results (Plant studies + OpenMC reference) ──▶ CSV/SVG & Typst PDFs
```

- **Dependencies:** Each reactor folder consumes [`atome-nuclear`](https://github.com/atome-project/atome-nuclear) (`atome-sdk` with the matching family feature, e.g., `sfr`, built atop [`atome-core`](https://github.com/atome-project/atome-core)) and versioned bundles from [`atome-ndgen`](https://github.com/atome-project/atome-ndgen).
- **Papers:** Publication-frozen papers live separately in [`atome-articles`](https://github.com/atome-project/atome-articles).
