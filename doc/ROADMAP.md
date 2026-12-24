# Roadmap — `atome-results`

This roadmap tracks the validation studies, hardware scorecards, and PDF reports published in `atome-results` from `M10` to `M35`.

For completed work (`M0`–`M9`), see [Done Milestones](DONE-MILESTONES.md). For release versions (`0.1.0` = `M10` through `1.0.0` = `M35`), see [Changelog](../CHANGELOG.md). For exact numeric pass/fail targets, see [Validation Thresholds](ROADMAP-VALIDATION-THRESHOLDS.md).

---

## Milestones

Each new validation milestone (`M20`–`M35`) begins with a focused literature sprint to collect primary experimental reports, benchmark specifications, and reference uncertainties before running simulations.

### M10 + M15 (`v0.1.0`) — Multi-Repo Layout, CI & GPU Baseline *(Status: Ready for release)*
- Organized reactor studies under `studies/<family>/<name>/` (`studies/sfr/superphenix/` with runnable `studies/sfr/superphenix/model`), alongside `benchmarks/`, `guide/`, and `templates/` inside `atome-results`.
- Renamed milestone-coded result paths to physics-domain names and verified standalone `make docs`, `make check-spx-model`, unified Cargo workspace, and multi-job CI.
- Cross-hardware benchmark table populated for `L4`, `A100` 80 GB, `G4 Blackwell`, and Apple M2 CPU.
- Host large binary archives (`bundle.h5`, OpenMC statepoints, compiled PDFs `> 10 MB`) on GitHub Releases with SHA-256 manifests.

### M11 (`v0.2.0`) — Full `JEFF-3.3` `OpenMC` CE Completion & `H100` Slot *(Status: In progress)*
- Compare Superphénix (`CMP`, `C1D`, and `Nominal` cores) using the 22/23-nuclide `JEFF-3.3` + `SPH` bundle against continuous-energy OpenMC and published commissioning measurements (Garcia et al., 2019).
- Populate optional `H100` (`sm_90`) column in `ATOME-BENCH-01` pending slot availability.
- Finalize `ATOME-REPORT-01 v3.0` once the multi-seed VPS OpenMC CE pack completes.

### M20 (`v0.4.0`) — Expand Validation to Water, Lead, and Molten-Salt Reactors *(Status: Planned)*
- **Literature sprint:** Collect primary benchmark specifications and experimental references for CASL `VERA` (PWR problems 1–5), a low-void `ASTRID`-type sodium core (an open core specification such as `ESFR-SMART`, plus the published APOLLO3 vs. `TRIPOLI-4` results of Faure 2019 and Guasch 2023), and `MSRE` / `ALFRED` / `MYRRHA` (MSR/LFR).
- Add **`studies/pwr/vera/`** (VERA Light Water Reactor progression benchmarks 1–5) vs. OpenMC and published VERA data.
- Add **`studies/sfr/astrid/`**: an axially heterogeneous, low-void sodium fast reactor core with an upper sodium plenum. This is the configuration where APOLLO3 has published accuracy against Monte Carlo, so it gives a like-for-like comparison (`studies/sfr/ebr2/` comes in at M30 with its SHRT loss-of-flow tests).
- Add **`studies/msr/msre/`** or **`studies/lfr/`** (molten-salt or lead-cooled fast reactor benchmarks).

### M25 (`v0.6.0`) — Self-Contained Lattice & Multi-Cycle Burnup Validation *(Status: Planned)*
- **Literature sprint:** Gather published lattice and multi-cycle burnup benchmarks (`APOLLO3-SFR` / Berche 2015, APOLLO3 2D/1D lattice timings and `TRIPOLI-4` comparisons / Faure 2019 and Guasch 2023, `TRIPOLI-4` / `OpenMC` color-set studies, and `VERA` depletion references).
- Compare `atome-core`'s native 2D/1D lattice solver directly against OpenMC reference runs on `studies/sfr/superphenix/`, `studies/pwr/vera/`, and the axially heterogeneous `studies/sfr/astrid/` core (nominal and voided).
- Publish the lattice-step timings next to the published APOLLO3 timings for the same scheme, with the hardware stated on both sides.
- Validate multi-cycle refueling and heavy-metal / fission-product burnup inventories over full reactor cycles.

### M30 (`v0.8.0`) — Whole-Plant Transient & Zero-Fortran Parity Compendium *(Status: Planned)*
- **Literature sprint:** Collect whole-plant transient benchmark specifications (`IAEA-TECDOC-1703` Phénix natural circulation, `EBR-II SHRT-17/45R`, and `VERA` RIA/MSLB safety cases).
- Verify end-to-end zero-Fortran, zero-OpenMC production runs against `NJOY2016`-generated bundles across all reactor suites.
- Add **`studies/sfr/ebr2/`** (`SHRT-17` and `SHRT-45R` loss-of-flow tests).
- Publish full-plant safety transient studies (loss-of-flow with sodium boiling, natural circulation, and statistical 95/95 uncertainty bounds).

### M35 (`v1.0.0`) — Multi-Library Compendium & Data Assimilation *(Status: Planned)*
- **Literature sprint:** Compile integral experimental databases (`ICSBEP` / `IRPhEP` fast and thermal suites and `COMAC` assimilation benchmarks) for multi-library `C - E` and `GLLS` validation.
- Publish side-by-side accuracy matrices across `JEFF-3.3`, `JEFF-4.0`, `ENDF/B-VIII.1`, and `JENDL-5`.
- Quantify uncertainty reductions before and after experimental data assimilation (`GLLS`) with automated milestone PDF releases.

---

## Companion Roadmaps

- [`atome-core` Roadmap](https://github.com/atome-project/atome-core/blob/main/doc/ROADMAP.md)
- [`atome-ndgen` Roadmap](https://github.com/atome-project/atome-ndgen/blob/main/doc/ROADMAP.md)
