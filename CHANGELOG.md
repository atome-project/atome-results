# Changelog — `atome-results`

All notable changes to **`atome-results`** are documented in this file.

The initial **`0.1.0`** release aligns with `atome-core 0.1.0` and `atome-nuclear 0.1.0`, packaging the `M10` benchmark/validation suite and `M15` one-folder-per-reactor layout.

## Version Map (`0.1.0` → `1.0.0`)

| Version | Milestone | Status | Goal in `atome-results` |
| :--- | :--- | :--- | :--- |
| **`0.1.0`** | **M10 + M15** | Ready for release | One-folder-per-reactor layout, domain-named outputs, `G4`/`A100`/`L4`/`M2` scorecard, unified Cargo workspace, standalone PDFs, and multi-job CI |
| **`0.2.0`** | **M11 + Thermal/PWR Suite** | Ready for release | `c5g7-bench` (OECD/NEA C5G7 2D), `VERA P1–P5`, 193-FA MIT `BEAVRS` (`978.41 ppm` vs `975.0 ppm`), `thermal-depletion-study` (`atom_err=5.43e-16`, `interp_err=14.539 pcm`, `gate=true`), `spx-het-sph` (`+0.0000 pcm`), `emit-openmc-pwr`, `colab_pwr_openmc_ce.sh`, native `--no-njoy` `JEFF-3.3` parity (`+22.9 pcm` SPX), live `v0.2.0` G4/A100 Gate 3 & A100 GRRT |
| **`0.4.0`** | **M20** | Offline complete *(external CE pending)* | Multi-reactor validation (`studies/nuclear/pwr/vera/`, low-void `studies/nuclear/sfr/astrid/`, `studies/nuclear/msr/msre/`) vs. OpenMC CE |
| **`0.6.0`** | **M25** | Offline complete *(external parity pending)* | Self-contained native 2D/1D lattice parity harness & multi-cycle 180-nuclide burnup validation |
| **`0.8.0`** | **M30** | Offline complete *(external parity pending)* | Whole-plant transients (`ebr2`, `phenix`), `--oracle` dual-oracle dashboard, `NJOY`-free parity script, and `atome-ndgen` rename sync |
| **`1.0.0`** | **M35** | Offline complete *(external archives pending)* | Multi-library (`JEFF-3.3`/`4.0`, `ENDF/B-VIII.1`, `JENDL-5`) + CSR `GPT`/`GLLS` assimilation harness & report |

Details and numeric pass/fail gates: [doc/ROADMAP.md](doc/ROADMAP.md) · [doc/ROADMAP-VALIDATION-THRESHOLDS.md](doc/ROADMAP-VALIDATION-THRESHOLDS.md).

---

## [0.2.0] - 2026-12-31 — Multi-Reactor, Astrophysics, Cosmology & Performance Freeze

### Added
- **`ATOME-REPORT-01 v0.2.0` (`report-superphenix-v0.2.0`) technical revision:** Resolved external referee review findings (`35 pp.`, `0` warnings) — tempered title/abstract and verification-vs-validation framing, added List of Tables and 1-page Master Nomenclature & Unit Conventions, separated frozen solver SHAs (`atome-core@988a7a24`, `atome-nuclear@0f63afd7`, `atome-results@3adc2ce5`) from annotated report snapshot tag `report-superphenix-v0.2.0`, added self-contained governing equations (`ΔP/P_0` in `%`), `95`-input UQ specification table, `KGH` model-bias assessment, Table 19 `ΔT_sub` column, explicit Table 3 gate units (`|Δk| < 1.0e-11`, `1.0e-6 pcm`), `report/assets/SHA256SUMS.txt` for Fig. 22 derivative, reconciled `21-SCP` S-curve (`ECCO-33`, `+4,743.57 pcm` inserted worth, `22.64 GiB` total 21-lane batch VRAM) vs. `JEFF-3.3` `-8,231.38 pcm`, added Regime A/B wall-time overheads (`27.7`/`14.3 s`), interpreted negative solidus margins and `93/93` unprotected `ULOF` boiling, qualified `ATG` Insight 3 (`64/93` screened solves carry no formal Wilks coverage; `83.61%` is only the i.i.d. `N=64, m=2` reference value), qualified `COMAC-V2` and Spearman rankings (`95%` null reference half-width `±0.20`, dominant associations), and added CC-BY-4.0 cover emblem attribution.
- **`ATOME-REPORT-01 v0.2.0` public-Drive rebuild:** Rebuilt `studies/nuclear/sfr/superphenix/report/atome-study-superphenix.typ` (`31 pp.`, `0` warnings) strictly from curated summary CSVs/SVGs (`110` files + metadata, `4.18 MB`, scoped SHA-256 manifests) extracted from the verified public Google Drive `v0.2.0` `CPU Standard (10/10 PASS)` and `GPU Blackwell G4 Extreme (16/16 PASS, 33m 14s)` runs (full raw outputs stay on Drive).
- **Track E stars & continuous-MC studies:** Added `studies/astro/stars/` (`stars-model`, `main_stars.pdf`: Type II SN, kilonova `GW170817`, `TDE`) and `studies/nuclear/mc/` (`mc-model`, `main_mc.pdf`), plus Cosmology (`FLRW`/`ΛCDM`/HUDF) coverage.
- **CPU Pass 3 PMU & L4 `sm_89` Pass 2 GPU archives:** Archived full Apple M2 PMU (Pass 3) and NVIDIA L4 `sm_89` (Pass 2) microbenchmark/silicon-cert datasets across all layers.
- **Documentation overhaul (`16/16` Typst PDFs, `0` warnings):** Upgraded `ATOME-GUIDE-01` (`guide/main_guide.typ`) and `ATOME-BENCH-01` (`benchmarks/main_benchmarks.typ`) to `v2.0`, synced `templates/references.yml`, updated all study reports, and verified `make scorecard` (`PASS=26 FAIL=0`).
- **Nuclear / Astro study separation & 3 runnable astrophysics studies:** Moved reactor studies under `studies/nuclear/{sfr,pwr,msr}/` and added `studies/astro/black_hole/schwarzschild/` (`schwarzschild-bh-model`, `main_schwarzschild_bh.pdf`, live A100-80GB 18K True IMAX & v5 Planck+Lupton `asinh`), `studies/astro/black_hole/kerr/` (`kerr-bh-model`, `main_kerr_bh.pdf`, outgoing Kerr–Schild RK4 & Bardeen D-shadow), and `studies/astro/galaxy/` (`galaxy-nbody-model`, `main_galaxy.pdf`, Z-up spiral & major merger), bringing the workspace to **11 crates** and **12 Typst PDFs** (`make docs-astro`). Patched `atome-astro` in `.cargo/config.toml{,.example}` and added `atome-mc`/`atome-astro` sibling checkouts in `.github/workflows/ci.yml`.
- **Reactor studies (`M20` / `M30`):** Added/upgraded runnable workspace models and standalone Typst reports for `studies/nuclear/sfr/astrid/` (`astrid-model`, `main_astrid.pdf`), `studies/nuclear/sfr/phenix/` (`phenix-model`, `main_phenix.pdf`), `studies/nuclear/sfr/ebr2/` (`ebr2-model`, `main_ebr2.pdf`, `SHRT-17` / `SHRT-45R`), `studies/nuclear/pwr/vera/` (`vera-model`, `main_vera.pdf`, `atome-sdk` `pwr` feature, VTU export unit test), and `studies/nuclear/msr/msre/` (`msre-model`, `main_msre.pdf`, `atome-sdk` `msr` feature), bringing the root workspace to **7 crates** (`atome-sfr-bench` + **6** study models). Added `.cargo/config.toml{,.example}` patches for `atome-pwr` and `atome-msr` (keeping `0` unused-patch Cargo warnings).
- **CLI runners & reports (`M25` / `M30` / `M35`):** Added `lattice-burnup-study` (`runners/sfr-bench/src/studies_m25.rs`), `--oracle openmc|atome-mc|dual` + `oracle-dashboard` (`runners/sfr-bench/src/oracle.rs`), `multilib-glls-study` (`runners/sfr-bench/src/studies_m35.rs`), `scripts/check_njoy_free_parity.sh` (`< 10 pcm` gate), `runners/sfr-bench/README.md`, and `benchmarks/main_m35_assimilation.typ`.
- **`Makefile` & verification integration:** Expanded `test` to run all workspace unit tests (`109` active passing across all `7` crates + `7` ignored timing baselines), `33` workspace doc-tests (`19` runner + `14` across the `6` study models), `3` prototype integration tests, and all `6` study binaries (`--locked`); verified `6/6` live OxCaml↔Rust `cross_language` tests; upgraded `scripts/check_rust_style.sh` to enforce unique canonical 90-col section banners (`72` files, `507` banners, `0 UNSAFE`, `0` issues); expanded `docs` to all `9/9` Typst PDFs (`0` warnings, adding `docs-studies` and `docs-m35`); and added `check-njoy-free-parity`, `lattice-burnup-study`, `multilib-glls-study`, and `oracle-dashboard`.

### Changed
- Synced `atome-ndgen` `M11` package rename (`atome_service_a` → `atome-ndgen`) across `runners/sfr-bench/tests/cross_language.rs` (plus `reconr-check`/`inventory-info` test), `scripts/bench_1968.sh`, `scripts/colab.sh`, and `guide/main_guide.typ` (retaining `ATOME_SERVICE_A_BIN` fallback in shell scripts/tests).
- External/hardware items remain honestly open: Sunday `JEFF-3.3` OpenMC + GPU campaign, live `H100`, `> 10 MB` GitHub Releases, post-`0.1.0` `crates.io` patch removal, and external nuclear-data archive runs (`JEFF-3.3`/`4.0`, `ENDF/B-VIII.1`, `JENDL-5`, `NJOY2016`, `OpenMC`, `atome-mc`).

---

## [0.1.0] — Initial Release (`M10` + `M15` Multi-Repo Layout & CI)

### Added
- Packed reactor studies under `studies/<family>/<name>/` (active: `studies/nuclear/sfr/superphenix/`, incl. runnable `studies/nuclear/sfr/superphenix/model` calling `atome-nuclear`'s `atome-sdk` with `features = ["sfr"]`; guide: `studies/README.md`), alongside `benchmarks/`, `guide/`, `templates/`, `scripts/`, `Makefile`, and `.github/workflows/ci.yml`.
- Completed `G4 Blackwell` (`0.759 s`, `72.72`/`61.37 GiB` Hero `N=93`), `A100` 80 GB (`1.76 s`, `72.15`/`61.34 GiB` Hero `N=93`, `18.57 s` S-curve, `115.64 s` `deplete-3d`), and `L4` (`2.65 s`). See [doc/DONE-MILESTONES.md](doc/DONE-MILESTONES.md).
- Added unified root Cargo workspace (`Cargo.toml`, `resolver = "3"`, `rust-version = "1.89"`, strict `[workspace.lints]`), `rustfmt.toml`, `deny.toml`, portable `.cargo/config.toml.example`, `scripts/check_rust_style.sh`, and multi-job CI (`typst-reports`, `rust-check` on Linux/macOS, `hygiene`, `msrv`, `ci-gate`).

### Changed
- Renamed `235` milestone-coded directories, CSVs, SVGs, and `check_m10_scorecard.sh` to physics-domain names (`kernel_closures/`, `core_scorecard/`, `nodal_cmfd/`, `subchannel_zoom/`, `bepu_synthetic/`, `bepu_jeff33/`, `pin_cutouts/`, `openmc_ce_validation/`, `fullcore_workflows/`, `check_validation_scorecard.sh`).
- Rewrote relative Typst paths so `make docs` compiles `main_results.pdf`, `main_benchmarks.pdf`, and `main_guide.pdf` standalone, and switched `rust-toolchain.toml` to `stable`.
- Removed unused `templates/assets/logo_atome.png` (3.8 MB) and empty `ci/.gitkeep`.
