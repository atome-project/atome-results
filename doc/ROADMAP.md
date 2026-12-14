# Roadmap — `atome-results`

This roadmap tracks the validation studies, hardware scorecards, and PDF reports published in `atome-results` from `M10` to `M35`.

For completed work (`M0`–`M9`), see [Done Milestones](DONE-MILESTONES.md). For release versions (`0.1.0` = `M10` through `1.0.0` = `M35`), see [Changelog](../CHANGELOG.md). For exact numeric pass/fail targets, see [Validation Thresholds](ROADMAP-VALIDATION-THRESHOLDS.md).

---

## Milestones

### M10 (`v0.1.0`) — Superphénix Full `JEFF-3.3` Validation (Before the Repo Split)
- Compare Superphénix (`CMP`, `C1D`, and `Nominal` cores) using the 23-nuclide `JEFF-3.3` + `SPH` bundle against continuous-energy OpenMC and published commissioning measurements (Garcia et al., 2019).
- Complete the cross-hardware benchmark table across L4, A100, G4 Blackwell, H100, and Apple M2 CPU (`ATOME-BENCH-01`).
- Publish `ATOME-REPORT-01 v3.0` with complete data-to-figure traceability.

### M15 (`v0.2.0`) — Multi-Repo Restructuring & Artifact Hygiene
- Move `superphenix/`, `phenix/`, `oecd-sfr/`, `benchmarks/`, and Typst templates cleanly into `atome-results`.
- Configure each reactor folder to call `atome-core` through `atome-sdk` with pinned `atome-core` and `atome-ndgen` versions.
- Move large binary archives (`bundle.h5`, OpenMC statepoints, compiled PDFs) to GitHub Releases with SHA-256 manifests.

### M20 (`v0.4.0`) — Expand Validation to Water, Lead, and Molten-Salt Reactors
- Add **`vera-pwr/`** (VERA Light Water Reactor progression benchmarks 1–5) vs. OpenMC and published VERA data.
- Add **`ebr2/`** or **`astrid/`** (additional sodium fast reactor benchmarks).
- Add **`msre/`** or **`lfr/`** (molten-salt or lead-cooled fast reactor benchmarks).

### M25 (`v0.6.0`) — Self-Contained Lattice & Multi-Cycle Burnup Validation
- Compare `atome-core`'s native 2D lattice solver directly against OpenMC reference runs on `superphenix/` and `vera-pwr/`.
- Validate multi-cycle refueling and heavy-metal / fission-product burnup inventories over full reactor cycles.

### M30 (`v0.8.0`) — Whole-Plant Transient & Zero-Fortran Parity Compendium
- Verify end-to-end zero-Fortran, zero-OpenMC production runs against `NJOY2016`-generated bundles across all reactor suites.
- Publish full-plant safety transient studies (loss-of-flow with sodium boiling, natural circulation, and statistical 95/95 uncertainty bounds).

### M35 (`v1.0.0`) — Multi-Library Compendium & Data Assimilation
- Publish side-by-side accuracy matrices across `JEFF-3.3`, `JEFF-4.0`, `ENDF/B-VIII.1`, and `JENDL-5`.
- Quantify uncertainty reductions before and after experimental data assimilation (`GLLS`) with automated milestone PDF releases.

---

## Companion Roadmaps

- [`atome-core` Roadmap](https://github.com/atome-project/atome-core/blob/main/doc/ROADMAP.md)
- [`atome-ndgen` Roadmap](https://github.com/atome-project/atome-ndgen/blob/main/doc/ROADMAP.md)
