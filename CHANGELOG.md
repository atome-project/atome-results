# Changelog — `atome-results`

All notable changes to **`atome-results`** are documented in this file.

The initial **`0.1.0`** release aligns with `atome-core 0.1.0` and `atome-nuclear 0.1.0`, packaging the `M10` benchmark/validation suite and `M15` one-folder-per-reactor layout.

## Version Map (`0.1.0` → `1.0.0`)

| Version | Milestone | Status | Goal in `atome-results` |
| :--- | :--- | :--- | :--- |
| **`0.1.0`** | **M10 + M15** | Ready for release | One-folder-per-reactor layout, domain-named outputs, `G4`/`A100`/`L4`/`M2` scorecard, unified Cargo workspace, standalone PDFs, and multi-job CI |
| **`0.2.0`** | **M11** | In progress *(VPS OpenMC + optional H100)* | Multi-seed `JEFF-3.3` Superphénix continuous-energy `OpenMC` `C - E` completion & optional `H100` slot |
| **`0.4.0`** | **M20** | Planned | Multi-reactor validation (`studies/pwr/vera/`, low-void `studies/sfr/astrid/`, `studies/msr/msre/`/`studies/lfr/`) vs. OpenMC CE |
| **`0.6.0`** | **M25** | Planned | Self-contained native 2D/1D lattice parity benchmarks & 3-cycle burnup validation |
| **`0.8.0`** | **M30** | Planned | Zero-Fortran / zero-OpenMC production parity regression and whole-plant transient studies |
| **`1.0.0`** | **M35** | Planned | Multi-library (`JEFF-3.3`/`4.0`, `ENDF/B-VIII.1`, `JENDL-5`) + `GLLS`-assimilated compendium |

Details and numeric pass/fail gates: [doc/ROADMAP.md](doc/ROADMAP.md) · [doc/ROADMAP-VALIDATION-THRESHOLDS.md](doc/ROADMAP-VALIDATION-THRESHOLDS.md).

---

## [0.1.0] — Initial Release (`M10` + `M15` Multi-Repo Layout & CI)

### Added
- Packed reactor studies under `studies/<family>/<name>/` (active: `studies/sfr/superphenix/`, incl. runnable `studies/sfr/superphenix/model` calling `atome-nuclear`'s `atome-sdk` with `features = ["sfr"]`; guide: `studies/README.md`), alongside `benchmarks/`, `guide/`, `templates/`, `scripts/`, `Makefile`, and `.github/workflows/ci.yml`.
- Completed `G4 Blackwell` (`0.759 s`, `72.72`/`61.37 GiB` Hero `N=93`), `A100` 80 GB (`1.76 s`, `72.15`/`61.34 GiB` Hero `N=93`, `18.57 s` S-curve, `115.64 s` `deplete-3d`), and `L4` (`2.65 s`). See [doc/DONE-MILESTONES.md](doc/DONE-MILESTONES.md).
- Added unified root Cargo workspace (`Cargo.toml`, `resolver = "3"`, `rust-version = "1.89"`, strict `[workspace.lints]`), `rustfmt.toml`, `deny.toml`, portable `.cargo/config.toml.example`, `scripts/check_rust_style.sh`, and multi-job CI (`typst-reports`, `rust-check` on Linux/macOS, `hygiene`, `msrv`, `ci-gate`).

### Changed
- Renamed `235` milestone-coded directories, CSVs, SVGs, and `check_m10_scorecard.sh` to physics-domain names (`kernel_closures/`, `core_scorecard/`, `nodal_cmfd/`, `subchannel_zoom/`, `bepu_synthetic/`, `bepu_jeff33/`, `pin_cutouts/`, `openmc_ce_validation/`, `fullcore_workflows/`, `check_validation_scorecard.sh`).
- Rewrote relative Typst paths so `make docs` compiles `main_results.pdf`, `main_benchmarks.pdf`, and `main_guide.pdf` standalone, and switched `rust-toolchain.toml` to `stable`.
- Removed unused `templates/assets/logo_atome.png` (3.8 MB) and empty `ci/.gitkeep`.
