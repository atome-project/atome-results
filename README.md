# atome-results

**`atome-results`** holds all reactor studies, validation benchmarks, hardware scorecards, and Typst PDF reports for the **[Atome Project](https://github.com/atome-project)**.

It packs every reactor study under **`studies/<family>/<name>/`** (currently [`studies/sfr/superphenix/`](studies/sfr/superphenix/README.md), mirroring `atome-nuclear`'s family features — see [`studies/README.md`](studies/README.md)), consuming [`atome-nuclear`](https://github.com/atome-project/atome-nuclear) (built atop [`atome-core`](https://github.com/atome-project/atome-core)) through `atome-sdk` (`features = ["sfr"]`) and keeping result directories named by **physics domain** rather than internal milestone numbers.

---

## Quick Start

```bash
# Pre-publish local development (when sibling checkouts sit next to this repo):
cp .cargo/config.toml.example .cargo/config.toml

make check-all        # fmt-check, clippy, cuda-check, test, deny, machete, docs
make fmt-check        # cargo fmt --all -- --check + 90-col SPDX/banner style check
make clippy           # Workspace clippy with -D warnings
make test             # sfr-bench unit/prototype tests + superphenix-model
make docs             # Compile main_results.pdf, main_benchmarks.pdf, main_guide.pdf -> export/
make docs-results     # Compile ATOME-REPORT-01 (studies/sfr/superphenix/report/main_results.typ)
make docs-bench       # Compile ATOME-BENCH-01 (benchmarks/main_benchmarks.typ)
make docs-guide       # Compile ATOME-GUIDE-01 (guide/main_guide.typ)
make check-spx-model  # Build & run studies/sfr/superphenix/model against atome-nuclear's atome-sdk (sfr)
```

---

## Repository Layout

| Path | Contents |
| :--- | :--- |
| `studies/` | Reactor & physics studies organized as `studies/<family>/<name>/` (active: `studies/sfr/superphenix/`; see [`studies/README.md`](studies/README.md)) |
| `runners/sfr-bench/` | Superphénix / Phénix / OECD-NEA SFR benchmark & validation CLI (`atome-sfr-bench`) consuming `atome-core` and `atome-nuclear` |
| `benchmarks/` | Cross-hardware GPU results (`l4/`, `a100/`, `g4/`, `h100/`) and `ATOME-BENCH-01` |
| `guide/` | Plain-language visual handbook (`ATOME-GUIDE-01`) |
| `templates/` | Shared Typst layouts, notation macros, logo assets, and `references.yml` |
| `scripts/` | Colab/VPS runners, result pruner, `check_rust_style.sh`, and `check_validation_scorecard.sh` |
| `doc/` | Overview, done milestones, roadmap, validation thresholds, and documentation license |
| `.github/workflows/` | GitHub Actions CI (`ci.yml`): Typst PDFs, multi-OS Rust (`fmt`, `clippy`, `cuda-check`, `test`), hygiene (`shellcheck`, `deny`, `machete`), and MSRV `1.89` |
| `Makefile` | Root workspace commands for Rust checks, PDFs, GPU/Colab runners, and `studies/sfr/superphenix/model` |
| `CHANGELOG.md` | Version history and release map (`0.1.0` = `M10 + M15` to `1.0.0` = `M35`) |

---

## Domain-Named Result Folders

| Folder | Contents |
| :--- | :--- |
| `kernel_closures/` | Base kernel & closure verification summaries |
| `core_scorecard/` | Superphénix startup, `OECD/NEA` 3-core burnup, and `Phénix` `CRW` scorecards |
| `nodal_cmfd/` | Trigonal-Z Nodal `SP3` convergence, `odCMFD` speedup, and rod-cusping curves |
| `subchannel_zoom/` | Hot-assembly wire-wrapped `546`-subchannel zoom maps and summaries |
| `bepu_synthetic/` | Synthetic coupled steady & `CRW`/`ULOF` transient Wilks `95/95` envelopes |
| `bepu_jeff33/` | Live 22-nuclide `JEFF-3.3` two-sided `95/95` Wilks `BEPU` outputs |
| `pin_cutouts/` | Conformal 3D explicit 7-SA pin-mesh cutout parity maps |
| `openmc_ce_validation/` | Continuous-energy `OpenMC` `C - E` validation outputs |
| `fullcore_workflows/` | Full-core GPU S-curve, depletion, and transient workflow telemetry |

---

## Key Rules

- **One folder per reactor:** Every reactor model has its own geometry, runner configuration, reference checks, and outputs.
- **Light Git history:** Large binaries (`> 10 MB` HDF5 bundles, OpenMC statepoints, compiled PDFs) live on GitHub Releases with SHA-256 checksums.
- **Independent oracle:** OpenMC runs are stored strictly as an external Monte Carlo reference (`C - E`) to verify `atome-nuclear`.

---

## Documentation

- [**Overview (`doc/OVERVIEW.md`)**](doc/OVERVIEW.md) · [**Done Milestones (`doc/DONE-MILESTONES.md`)**](doc/DONE-MILESTONES.md) · [**Roadmap (`doc/ROADMAP.md`)**](doc/ROADMAP.md) · [**Validation Thresholds (`doc/ROADMAP-VALIDATION-THRESHOLDS.md`)**](doc/ROADMAP-VALIDATION-THRESHOLDS.md) · [**Changelog (`CHANGELOG.md`)**](CHANGELOG.md)

## Companion Repositories

- [`.github`](https://github.com/atome-project/.github) · [`atome-core`](https://github.com/atome-project/atome-core) · [`atome-nuclear`](https://github.com/atome-project/atome-nuclear) · [`atome-ndgen`](https://github.com/atome-project/atome-ndgen) · [`atome-articles`](https://github.com/atome-project/atome-articles) · [`atome-proof-layering`](https://github.com/atome-project/atome-proof-layering) · [`atome-mc`](https://github.com/atome-project/atome-mc)

## Licenses

- **Code and scripts:** MIT License ([`LICENSE`](LICENSE)).
- **Documentation, figures, reports, and non-code assets:** CC-BY 4.0 ([`doc/LICENSE`](doc/LICENSE)).
