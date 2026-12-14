# Changelog — `atome-results`

All notable changes to **`atome-results`** will be documented in this file.

Releases follow a shared project scale where **`0.1.0`** corresponds to Milestone **`M10`** (the first complete release) and **`1.0.0`** corresponds to Milestone **`M35`** (the final roadmap goal).

## Version Map (`0.1.0` → `1.0.0`)

| Version | Milestone | Goal in `atome-results` |
| :--- | :--- | :--- |
| **`0.1.0`** | **M10** | Full 23-nuclide `JEFF-3.3` Superphénix `C - E` validation (`ATOME-REPORT-01 v3.0`) and `H100`/`G4`/`A100`/`L4`/`M2` scorecard |
| **`0.2.0`** | **M15** | Clean one-folder-per-reactor layout driven by `atome-sdk`, with release-hosted binary artifacts (`< 50 MB` clone) |
| **`0.4.0`** | **M20** | Multi-reactor validation folders (`vera-pwr/`, `ebr2/`/`astrid/`, `msre/`/`lfr/`) vs. OpenMC CE |
| **`0.6.0`** | **M25** | Self-contained native lattice parity benchmarks and 3-cycle burnup validation (`superphenix/` & `vera-pwr/`) |
| **`0.8.0`** | **M30** | Zero-Fortran / zero-OpenMC production parity regression and whole-plant transient safety studies |
| **`1.0.0`** | **M35** | Multi-library (`JEFF-3.3`/`4.0`, `ENDF/B-VIII.1`, `JENDL-5`) + `GLLS`-assimilated validation compendium |

Details and numeric pass/fail gates: [doc/ROADMAP.md](doc/ROADMAP.md) · [doc/ROADMAP-VALIDATION-THRESHOLDS.md](doc/ROADMAP-VALIDATION-THRESHOLDS.md).

---

## [Unreleased]

### Added
- Initialized the standalone `atome-results` repository scaffold (`ci/`, `doc/`, `scripts/`, `templates/`, `superphenix/`, `Makefile`).
- Added dual licensing: MIT ([`LICENSE`](LICENSE)) for scripts and runner code, and CC-BY 4.0 ([`doc/LICENSE`](doc/LICENSE)) for documentation, figures, and reports.
- Added plain-language documentation covering the repository layout ([`doc/OVERVIEW.md`](doc/OVERVIEW.md)), already-completed studies ([`doc/DONE-MILESTONES.md`](doc/DONE-MILESTONES.md)), future roadmap ([`doc/ROADMAP.md`](doc/ROADMAP.md)), and numeric pass/fail gates ([`doc/ROADMAP-VALIDATION-THRESHOLDS.md`](doc/ROADMAP-VALIDATION-THRESHOLDS.md)).

### Planned for `0.1.0` (`M10`)
- Score Superphénix `CMP`, `C1D`, and `Nominal` cores on the 23-nuclide `JEFF-3.3` + `SPH` bundle against continuous-energy OpenMC and Garcia et al. (2019).
- Populate `ATOME-BENCH-01` across `L4`, `A100`, `G4 Blackwell`, `H100`, and `M2 CPU`.
- Publish `ATOME-REPORT-01 v3.0` with full traceability from specification to proof, test, and result.

---

## Pre-`0.1.0` Prototype History (`M0`–`M9`)

Superphénix 919-assembly `CMP` geometry validation, `OECD/NEA` and `Phénix` benchmarks, cross-GPU speed scorecards, live `A100` `JEFF-3.3` `BEPU` and Tier 3 pin-cutout runs, and monographs (`ATOME-REPORT-01 v2.0`, `ATOME-BENCH-01`, `ATOME-GUIDE-01`) were completed in the prototype monorepo before the split. See [doc/DONE-MILESTONES.md](doc/DONE-MILESTONES.md) for the full list.
