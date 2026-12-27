# Roadmap — `atome-results`

This roadmap tracks the validation studies, hardware scorecards, and PDF reports published in `atome-results` from `M10` to `M35`.

For completed work (`M0`–`M9`), see [Done Milestones](DONE-MILESTONES.md). For release versions (`0.1.0` = `M10` through `1.0.0` = `M35`), see [Changelog](../CHANGELOG.md). For exact numeric pass/fail targets, see [Validation Thresholds](ROADMAP-VALIDATION-THRESHOLDS.md).

---

## Milestones

Each new validation milestone (`M20`–`M35`) begins with a focused literature sprint to collect primary experimental reports, benchmark specifications, and reference uncertainties before running simulations.

### M10 + M15 (`v0.1.0`) — Multi-Repo Layout, CI & GPU Baseline *(Status: Ready for release)*
- Organized reactor studies under `studies/<family>/<name>/` (expanded on `dev/0.2.0` to **7 workspace crates**: `atome-sfr-bench` + **6 runnable study models**), alongside `benchmarks/`, `guide/`, and `templates/` inside `atome-results`.
- Renamed milestone-coded result paths to physics-domain names and verified standalone `make docs` (**9/9** Typst PDFs, `0` warnings), `make check-all` (`0` Cargo/clippy/rustdoc/style warnings), `6/6` OxCaml↔Rust `cross_language` tests, unified Cargo workspace, and multi-job CI.
- Cross-hardware benchmark table populated for `L4`, `A100` 80 GB, `G4 Blackwell`, and Apple M2 CPU.
- Host large binary archives (`bundle.h5`, OpenMC statepoints, compiled PDFs `> 10 MB`) on GitHub Releases with SHA-256 manifests.

### M11 (`v0.2.0`) — Full `JEFF-3.3` `OpenMC` CE Completion & `H100` Slot *(Status: In progress)*
- Compare Superphénix (`CMP`, `C1D`, and `Nominal` cores) using the 22/23-nuclide `JEFF-3.3` + `SPH` bundle against continuous-energy OpenMC and published commissioning measurements (Garcia et al., 2019).
- Populate optional `H100` (`sm_90`) column in `ATOME-BENCH-01` pending slot availability.
- Finalize `ATOME-REPORT-01 v3.0` once the multi-seed VPS OpenMC CE pack completes.

### M20 (`v0.4.0`) — Expand Validation to Water, Lead, and Molten-Salt Reactors *(Status: Offline complete; external CE parity pending)*
- **Literature sprint & offline study models:** Built runnable models and standalone Typst reports for **`studies/nuclear/sfr/astrid/`** (`astrid-model`, `main_astrid.pdf`, 37-SA CFV core with APOLLO3/Faure 2019 gates), **`studies/nuclear/pwr/vera/`** (`vera-model`, `main_vera.pdf`, `atome-sdk` `pwr` feature, `Xyz3dMesh`, `WaterEos`, critical boron search, W-3 DNBR, VTU export test), and **`studies/nuclear/msr/msre/`** (`msre-model`, `main_msre.pdf`, `atome-sdk` `msr` feature, `RzMesh`, `SaltEos::flibe()`, precursor drift).
- **Pending external data:** Replace representative synthetic 2G cross sections with external `JEFF-3.3` / `OpenMC` CE archive runs (and optional `studies/lfr/`).

### M25 (`v0.6.0`) — Self-Contained Lattice & Multi-Cycle Burnup Validation *(Status: Offline verified; external parity pending)*
- **Offline runner & reports:** Live-verified `atome-sfr-bench lattice-burnup-study` (`make lattice-burnup-study`: 2D MOC reflective/periodic `dk_pcm=0.000`, 6-slice `2D/1D` axial balance `1.87e-15`, `180`-nuclide 3-cycle burnup `mb_err=2.09e-15`, all `4/4` offline gates true), emitting `lattice_2d1d_summary.csv` and `multicycle_180_summary.csv` with APOLLO3 (Faure 2019, Guasch 2023) citation columns.
- **Pending external data:** Compare directly against external `OpenMC` CE reference runs, published hardware-stated APOLLO3 timings, and full-cycle burnup inventory datasets.

### M30 (`v0.8.0`) — Whole-Plant Transient & Zero-Fortran Parity Compendium *(Status: Offline verified; external parity pending)*
- **Offline models, dual-oracle & parity tooling:** Added **`studies/nuclear/sfr/ebr2/`** (`ebr2-model`, `main_ebr2.pdf`: `SHRT-17` and `SHRT-45R` `300 s` transients) and upgraded **`studies/nuclear/sfr/phenix/`** (`phenix-model`, `main_phenix.pdf`: `IAEA-TECDOC-1703` & `ACLP` natural circulation). Live-verified `--oracle openmc|atome-mc|dual`, `atome-sfr-bench oracle-dashboard` (`make oracle-dashboard`: `10` rows / `4` domains), `scripts/check_njoy_free_parity.sh` (`make check-njoy-free-parity --dry-run` OK, `< 10 pcm` gate), and synced `atome-ndgen` (`atome-ndgen 0.1.0`, `116/116` tests, `217 Qed.`) + `atome-mc` (`MC-2` HDF5+ACE / `MC-3` / `MC-4` offline ready).
- **Pending external data:** Execute live `NJOY`-free vs `NJOY2016` bundle comparisons (`JEFF-3.3` archives) and live dual-oracle promotion runs against external `OpenMC` / `atome-mc` campaign outputs.

### M35 (`v1.0.0`) — Multi-Library Compendium & Data Assimilation *(Status: Offline verified; external archive runs pending)*
- **Offline runner & report:** Live-verified `atome-sfr-bench multilib-glls-study` (`make multilib-glls-study`: `6` benchmarks, `4` params, exact CSR discrete-adjoint `GPT` orthogonality `1.89e-18`, `sig_k_pcm=2087.5 -> 247.4`, `chi2_exp=25.544 -> 0.034` across `JEFF-3.3`, `JEFF-4.0`, `ENDF/B-VIII.1`, and `JENDL-5` slots) and standalone Typst report `benchmarks/main_m35_assimilation.typ` (`make docs-m35`, `0` warnings).
- **Pending external data:** Populate matrices with external `JEFF-3.3`, `JEFF-4.0`, `ENDF/B-VIII.1`, and `JENDL-5` evaluations and automate GitHub Releases milestone PDFs.

---

## Companion Roadmaps

- [`atome-core` Roadmap](https://github.com/atome-project/atome-core/blob/main/doc/ROADMAP.md)
- [`atome-nuclear` Roadmap](https://github.com/atome-project/atome-nuclear/blob/main/doc/ROADMAP.md)
- [`atome-ndgen` Roadmap](https://github.com/atome-project/atome-ndgen/blob/main/doc/ROADMAP.md)
- [`atome-mc` Roadmap](https://github.com/atome-project/atome-mc/blob/main/doc/ROADMAP.md)
