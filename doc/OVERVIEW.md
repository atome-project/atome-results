# Overview — `atome-results`

**`atome-results`** hosts reactor studies, cross-hardware benchmarks, visual guides, and Typst PDF reports for [`atome-project`](https://github.com/atome-project).

The repository is a **7-crate Cargo workspace** (`atome-sfr-bench` plus **6 runnable reactor models** across `sfr`, `pwr`, and `msr`) publishing **9 standalone Typst PDFs** (`0` warnings) with **`0` Cargo/clippy/rustdoc/style warnings** (`72` files, `507` unique 90-col banners, `0 UNSAFE`), **`109` active workspace unit tests** (`7` ignored heavy timing baselines), **`33` workspace doc-tests**, **`3` prototype integration tests**, and **`6/6` live OxCaml↔Rust `cross_language` tests**.

---

## Directory Structure

```text
.
├── .cargo/config.toml.example            # Portable sibling-checkout patch template (pre-publish)
├── .clippy.toml                          # Clippy thresholds & test-allowance rules
├── .github/workflows/ci.yml              # CI (9 Typst PDFs, multi-OS Rust, hygiene, MSRV 1.89.0)
├── CHANGELOG.md                          # Release history and version map (0.1.0 to 1.0.0)
├── Cargo.toml                            # Root workspace (7 crates: sfr-bench + 6 reactor study models)
├── LICENSE                               # MIT License (scripts and runner code)
├── Makefile                              # fmt-check, clippy, doc-check, test, 9 PDFs, studies, GPU runners
├── README.md                             # Landing page, senior-SWE onboarding map, and quick start
├── SECURITY.md                           # Private disclosure and archive SHA-256 posture
├── deny.toml                             # cargo-deny policy (licenses, advisories, bans)
├── rustfmt.toml                          # 90-column formatting policy
├── benchmarks/
│   ├── main_benchmarks.typ               # ATOME-BENCH-01 cross-hardware GPU scaling report
│   ├── main_m35_assimilation.typ         # Multi-library C-E schema & CSR GPT/GLLS assimilation report
│   └── results_gpu/                      # Per-GPU slots (l4/, a100/, g4/, h100/) + subchannel_zoom/
├── doc/
│   ├── ARCHITECTURE-GUIDE.md             # Diagrams (multi-repo pipeline, dual-oracle/NJOY-free, CI)
│   ├── CAMPAIGN-SPEC.md                  # Campaign closeout, multi-reactor & dual-oracle specification
│   ├── DONE-MILESTONES.md                # Completed baseline studies & workspace verification summary
│   ├── LICENSE                           # CC-BY 4.0 License (docs, figures, reports)
│   ├── OVERVIEW.md                       # This document
│   ├── ROADMAP-VALIDATION-THRESHOLDS.md  # APOLLO3-anchored numeric pass/fail gates
│   ├── ROADMAP.md                        # Upcoming studies (M10–M35)
│   └── TODO.md                           # Actionable dev/0.2.0 -> M35 checklist
├── guide/main_guide.typ                  # ATOME-GUIDE-01 plain-language visual guide
├── runners/
│   └── sfr-bench/                        # Multi-physics benchmark, BEPU, OpenMC CE, lattice/burnup,
│       ├── README.md                     #   dual-oracle & GLLS CLI (atome-sfr-bench) + module/RAM map
│       ├── src/                          #   verify/, demos/, benchmarks/, bepu/, validation/, gpu/,
│       │                                 #   oracle.rs, studies_m25.rs, studies_m35.rs
│       └── tests/                        #   atg_physics_prototype, jfnk_prototype, cross_language (6)
├── scripts/                              # Colab/VPS runners, check_njoy_free_parity.sh, prune_results.sh,
│                                         #   check_rust_style.sh, check_validation_scorecard.sh
├── studies/
│   ├── README.md                         # studies/<family>/<name>/ nomenclature, crates & PDF index
│   ├── sfr/
│   │   ├── superphenix/                  # 919-SA CMP/C1D/Nominal study (superphenix-model, main_superphenix.typ)
│   │   ├── astrid/                       # 37-SA CFV low-void core (astrid-model, main_astrid.typ)
│   │   ├── phenix/                       # EOL IAEA-TECDOC-1703 & ACLP study (phenix-model, main_phenix.typ)
│   │   └── ebr2/                         # SHRT-17 & SHRT-45R transients (ebr2-model, main_ebr2.typ)
│   ├── pwr/
│   │   └── vera/                         # CASL VERA P1–P5 PWR cluster (vera-model, main_vera.typ)
│   └── msr/
│       └── msre/                         # ORNL MSRE FLiBe core (msre-model, main_msre.typ)
└── templates/                            # Shared Typst common/, assets/, and references.yml
```

---

## How It Connects

```text
atome-ndgen (HDF5 bundle) + atome-nuclear (atome-sdk atop atome-core)
    ──▶ atome-results (atome-sfr-bench + 6 reactor study crates + OpenMC reference)
    ──▶ Domain-named CSV/SVG/VTU artifacts & 9 Typst PDFs (export/)
```

- **Dependencies:** Each reactor study model consumes [`atome-nuclear`](https://github.com/atome-project/atome-nuclear) (`atome-sdk` with the matching family feature — `sfr`, `pwr`, or `msr` — built atop [`atome-core`](https://github.com/atome-project/atome-core)) and versioned SHA-256 bundles from [`atome-ndgen`](https://github.com/atome-project/atome-ndgen).
- **Runner guide:** See [`../runners/sfr-bench/README.md`](../runners/sfr-bench/README.md) for the `atome-sfr-bench` CLI module map and peak-RAM invariants.
- **Papers:** Publication-frozen papers live separately in [`atome-articles`](https://github.com/atome-project/atome-articles).
