# Validation Thresholds — `atome-results`

These are the concrete numeric pass/fail gates required before closing each milestone in [ROADMAP.md](ROADMAP.md).

**Quick glossary of terms:**
- **`C - E`:** Calculated minus Experimental (or Reference) difference, measuring how close our solver matches real data or OpenMC.
- **OpenMC CE:** Continuous-energy OpenMC Monte Carlo simulation, used purely as an independent external reference.
- **pcm:** Per cent mille (`1e-5` reactivity), a standard unit for small reactivity differences.
- **RMS:** Root-mean-square error across all assemblies or fuel pins.

---

## M10 — Superphénix Full `JEFF-3.3` Validation

| Check | Pass Threshold |
| :--- | :--- |
| Superphénix assembly power map vs. OpenMC CE | Within `±1%` |
| Superphénix pin power map vs. OpenMC CE | Within `±2–3%` |
| Cross-hardware benchmark scorecard (`L4`, `A100`, `G4`, `H100`, `M2 CPU`) | All hardware slots populated and M10 speed gates green |
| `ATOME-REPORT-01 v3.0` monograph build | Compiles with zero warnings and 100% prose/table/figure data parity |

## M15 — Multi-Repo Restructuring & Artifact Hygiene

| Check | Pass Threshold |
| :--- | :--- |
| Repository clone size | Shallow clone `< 50 MB` (binaries `> 10 MB` hosted on GitHub Releases with SHA-256 checksums) |
| Reproducibility via `atome-sdk` | `make verify-all` reproduces all M10 results across every suite and compiles all Typst PDFs cleanly in CI |

## M20 — Expand Validation to Water, Lead, and Molten-Salt Reactors

| Check | Pass Threshold |
| :--- | :--- |
| New reactor reactivity (`vera-pwr/`, `ebr2/`/`astrid/`, `msre/`/`lfr/`) vs. OpenMC CE | Within `±100 pcm` |
| New reactor assembly power maps vs. OpenMC CE | Within `±1–2%` |
| Solver independence | Standalone Typst reports published with zero edits needed inside `atome-core` |

## M25 — Self-Contained Lattice & Multi-Cycle Burnup Validation

| Check | Pass Threshold |
| :--- | :--- |
| Native 2D lattice runs vs. OpenMC-assisted runs (`superphenix/` & `vera-pwr/`) | `<= 25 pcm` reactivity and `<= 0.5%` pin power RMS |
| Multi-cycle end-of-cycle burnup inventories vs. OpenMC depletion | Within `<= 1–5%` on heavy-metal and minor-actinide inventories |

## M30 — Whole-Plant Transient & Zero-Fortran Parity Compendium

| Check | Pass Threshold |
| :--- | :--- |
| Zero-Fortran `atome-ndgen` vs. `NJOY2016` across all reactor suites | `< 10 pcm` core-level reactivity parity |
| Zero-Fortran / zero-OpenMC production chain | Passes end-to-end on all supported reactors with GPU 95/95 safety envelopes; OpenMC regression remains green in CI |

## M35 — Multi-Library Compendium & Data Assimilation

| Check | Pass Threshold |
| :--- | :--- |
| Multi-library & assimilated release (`JEFF-3.3`, `JEFF-4.0`, `ENDF/B-VIII.1`, `JENDL-5`) | Tagged release automatically publishes updated PDFs, prior/posterior biases, 95/95 uncertainty bounds, and SHA-256 manifests |
