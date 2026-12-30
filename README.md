# atome-results

**`atome-results`** holds all reactor studies, validation benchmarks, hardware scorecards, and Typst PDF reports for the **[Atome Project](https://github.com/atome-project)**.

It is a **12-crate Cargo workspace** (`atome-sfr-bench` plus **7 nuclear reactor study models** under `studies/nuclear/` and **4 astrophysics study models** under `studies/astro/`) mirroring [`atome-nuclear`](https://github.com/atome-project/atome-nuclear)'s family feature gates (`sfr`, `pwr`, `msr`) and [`atome-astro`](https://github.com/atome-project/atome-astro) atop [`atome-core`](https://github.com/atome-project/atome-core) and [`atome-mc`](https://github.com/atome-project/atome-mc). All result directories are named by **physics domain** rather than internal development phases.

---

## Verified Workspace Status

| Gate / Inventory | Verified Count | Command |
| :--- | :--- | :--- |
| Cargo workspace crates | **12** (`atome-sfr-bench` + **7** nuclear + **4** astro models) | `Cargo.toml` |
| Workspace unit tests (`--lib`) | **109** active passing (`103` runner + `6` study models; `7` ignored heavy timing baselines) | `make test` |
| Workspace doc-tests (`--doc`) | **33** passing (`19` runner + `14` across study models) | `make test` |
| Prototype integration tests | **3** passing (`2` `atg_physics_prototype` + `1` `jfnk_prototype`) | `make test` |
| Cross-language OxCaml↔Rust tests | **6/6** passing (`atome-ndgen` → HDF5/JSON → Rust `atome-io`/`atome-neutronics`) | `OPAM_SWITCH=<switch> make test-cross-language` |
| Offline study runners & scorecard | **Verified** (`lattice-burnup-study`, `multilib-glls-study`, `oracle-dashboard`, `check-njoy-free-parity --dry-run`, `scorecard` **12/12** PASS / `0` FAIL) | `make lattice-burnup-study`, `make multilib-glls-study`, `make oracle-dashboard`, `make scorecard` |
| Typst PDF reports (`export/*.pdf`) | **13/13** compiling cleanly (**0** warnings) | `make docs` |
| Static checks & hygiene | **0** warnings (`fmt`, 90-col unique style: `72` files / `507` banners / `0 UNSAFE`, `clippy -D warnings`, `rustdoc -D warnings`, `cuda-check`, `deny`, `machete`) | `make check-all` |

---

## Senior-SWE Onboarding Map

### 1. How `atome-results` Connects to `atome-core`, `atome-nuclear`, and `atome-ndgen`

```text
atome-core (kernel, mesh, uq, viz)
   └── atome-nuclear (data, io, neutronics, depletion, th, sfr/pwr/msr, cuda, atome-sdk)
          ├── runners/sfr-bench (atome-sfr-bench CLI: benchmarks, BEPU, OpenMC CE, lattice/burnup, GLLS, dual-oracle)
          └── studies/nuclear/<family>/<name>/model (7 reactor crates consuming atome-sdk)
                 ├── sfr: superphenix-model, astrid-model, phenix-model, ebr2-model  (features = ["sfr"])
                 ├── pwr: beavrs-model, vera-model                                   (default-features = false, features = ["pwr"])
                 └── msr: msre-model                                                 (default-features = false, features = ["msr"])
atome-mc (kernel, adapter, cuda)
   └── atome-astro (rt, galaxy, stars)
          └── studies/astro/<domain>/model (4 astrophysics crates consuming atome-astro)
                 ├── black_hole/schwarzschild/model (schwarzschild-bh-model)
                 ├── black_hole/kerr/model          (kerr-bh-model)
                 ├── galaxy/model                   (galaxy-nbody-model)
                 └── stars/model                    (stars-model)
atome-ndgen (OxCaml nuclear-data builder) ──▶ SHA-256 HDF5 NuclearDataBundle ──▶ runners/sfr-bench + cross_language tests
```

For pre-publish local multi-repo development (when sibling checkouts `atome-core`, `atome-nuclear`, and `atome-ndgen` sit next to `atome-results`), copy the portable patch template once:

```bash
cp .cargo/config.toml.example .cargo/config.toml
```

### 2. Quick Start & Common Workflows

```bash
# Full local verification gate (fmt + style, clippy, rustdoc, cuda-check, all tests, deny, machete, 9 PDFs)
make check-all

# Individual quality checks
make fmt-check              # cargo fmt --all -- --check + scripts/check_rust_style.sh (90-col SPDX/banners)
make clippy                 # cargo clippy --workspace --all-targets --locked -- -D warnings
make doc-check              # RUSTDOCFLAGS="-D warnings" cargo doc --workspace --no-deps --locked
make cuda-check             # Feature-gated CUDA compile check for atome-sfr-bench
make test                   # 109 unit + 33 doc + 3 prototype tests + run all 6 reactor model binaries
make scorecard              # Multi-repo SQA & live GPU CSV gate summary (scripts/check_validation_scorecard.sh)

# Cross-language OxCaml <-> Rust bundle roundtrip suite (requires sibling atome-ndgen + opam switch)
OPAM_SWITCH=/path/to/oxcaml-switch make test-cross-language

# Compile Typst PDF reports into export/ (0 warnings)
make docs                   # All 13 Typst PDFs
make docs-superphenix       # Superphénix monograph       -> export/main_superphenix.pdf
make docs-bench             # Cross-hardware GPU report   -> export/main_benchmarks.pdf
make docs-guide             # Plain-language visual guide -> export/main_guide.pdf
make docs-studies           # 5 reactor study PDFs        -> export/main_{astrid,phenix,vera,msre,ebr2}.pdf
make docs-astro             # 4 astrophysics study PDFs   -> export/main_{schwarzschild_bh,kerr_bh,galaxy,stars}.pdf
make docs-m35               # Multi-library GLLS report   -> export/main_m35_assimilation.pdf

# Offline benchmark, assimilation, parity & dual-oracle workflows
make check-spx-model        # Run studies/nuclear/sfr/superphenix/model against atome-sdk (sfr)
make lattice-burnup-study   # 2D MOC / 2D-1D axial lattice & 180-nuclide multi-cycle burnup (studies_m25.rs)
make multilib-glls-study    # Multi-library C-E schema & exact CSR GPT/GLLS assimilation (studies_m35.rs)
make oracle-dashboard       # Dual-oracle (--oracle openmc|atome-mc|dual) 2-sigma promotion dashboard (oracle.rs)
make check-njoy-free-parity # Native atome-ndgen --no-njoy vs NJOY2016 < 10 pcm checker (--dry-run by default)
```

### 3. `atome-sfr-bench` CLI Architecture (`runners/sfr-bench/`)

`atome-sfr-bench` is the outer I/O boundary connecting pure solver crates (`atome-neutronics`, `atome-depletion`, `atome-th`, `atome-uq`, `atome-cuda`) to disk/visualization (`atome-io`, `atome-viz`). See [`runners/sfr-bench/README.md`](runners/sfr-bench/README.md) for the complete module map, subcommand catalog, and peak-RAM/buffer invariants.

Key subcommand families:

| Subcommand(s) | Source Module | Purpose |
| :--- | :--- | :--- |
| `verify-contracts`, `inspect-bundle`, `verify-2g-kinf` | `verify/contracts.rs`, `lib.rs` | Kernel contract checks, SHA-256 bundle validation, Bondarenko Doppler checks |
| `viz-demo`, `solve-eigen-demo`, `deplete-demo`, `th-demo`, `transient-demo`, `kgh-bench` | `demos/` | Self-contained 3D Hex-Z/RZ physics demos supporting `--precision` and `--oracle` |
| `emit-core-map`, `spx-bench`, `oecd-sfr-bench`, `phenix-crw-bench`, `spx-scorecard`, `nem-cmfd-bench`, `subchannel-bench`, `pin-cutout-bench`, `deplete-3d-bench`, `transient-3d-bench` | `benchmarks/` | Full-core 919-SA Superphénix, OECD/NEA 3-core, Phénix CRW, Trigonal-Z NEM/odCMFD, 546-subchannel zoom, Tier 3 pin-cutout, and 3D coupled burnup/transient drivers |
| `bepu-bench`, `bepu-hero`, `uq-ensemble`, `bepu-replot`, `atg-bench` | `bepu/`, `benchmarks/atg_bench.rs` | Batched 33G S-curves, 93-replica Wilks `95/95` steady & CRW/ULOF BEPU, 80 GB GPU flagship runs |
| `emit-openmc-core`, `spx-ce-bench`, `accuracy-pass` | `validation/` | Continuous-energy `OpenMC 0.15.3` deck emission, `C - E` scorecard, and data-vs-solver error attribution |
| `lattice-burnup-study` | `studies_m25.rs` | Reflective/periodic 2D MOC, 6-slice `2D/1D` axial traverse, and `180`-nuclide multi-cycle burnup (`APOLLO3` baselines) |
| `oracle-dashboard` (`--oracle openmc\|atome-mc\|dual`) | `oracle.rs` | Zero-dependency CSV/file-boundary dual-oracle `2 sigma` divergence & `N >= 3` release promotion gate |
| `multilib-glls-study` | `studies_m35.rs` | `JEFF-3.3`/`JEFF-4.0`/`ENDF/B-VIII.1`/`JENDL-5` `C - E` matrix + exact CSR discrete-adjoint `GPT` & `GLLS` assimilation |
| `dump-oracle`, `cuda-probe`, `cuda-verify-oracle`, `gpu-kernels-bench`, `profile-gpu`, `report-assets-gpu` | `gpu/` | Golden CPU-oracle export and `--features cuda` GPU verification & phased report suite |

---

## Repository Layout

| Path | Contents |
| :--- | :--- |
| `studies/` | Domain-separated studies: `studies/nuclear/` (**7** crates: `sfr/{superphenix,astrid,phenix,ebr2}`, `pwr/{beavrs,vera}`, `msr/msre`) and `studies/astro/` (**3** crates: `black_hole/{schwarzschild,kerr}`, `galaxy`); see [`studies/README.md`](studies/README.md) |
| `runners/sfr-bench/` | Multi-physics benchmark, validation, BEPU, lattice/burnup, dual-oracle, and GLLS CLI (`atome-sfr-bench`); see [`runners/sfr-bench/README.md`](runners/sfr-bench/README.md) |
| `benchmarks/` | Cross-hardware GPU result slots (`l4/`, `a100/`, `g4/`, `h100/`), `main_benchmarks.typ`, and `main_m35_assimilation.typ` |
| `guide/` | Plain-language visual simulation handbook (`main_guide.typ`) |
| `templates/` | Shared Typst layouts (`common/`), vector assets (`assets/`), and bibliography (`references.yml`) |
| `scripts/` | Colab/VPS runners (`colab.sh`, `colab_g4_hero.sh`, `colab_openmc_ce.sh`, `vps_openmc_*.sh`), `check_njoy_free_parity.sh`, `check_rust_style.sh`, `check_validation_scorecard.sh`, `prune_results.sh` |
| `doc/` | Overview, architecture diagrams, campaign spec, roadmap, validation thresholds, done milestones, TODO, and CC-BY 4.0 license |
| `.github/workflows/` | Multi-job CI (`ci.yml`): 9 Typst PDFs, multi-OS Rust (`fmt`, `clippy`, `cuda-check`, `test`, scorecard), hygiene (`shellcheck`, `deny`, `machete`), and MSRV `1.89.0` |
| `Makefile` | Root workspace targets for Rust checks, 9 Typst PDFs, offline studies, GPU/Colab runners, and all 6 reactor models |
| `CHANGELOG.md` | Version history and release map (`0.1.0` → `1.0.0`) |

---

## Typst PDF Reports (`make docs` → `export/`)

| Output PDF | Typst Source | Make Target | Scope |
| :--- | :--- | :--- | :--- |
| `export/main_superphenix.pdf` | `studies/nuclear/sfr/superphenix/report/main_superphenix.typ` | `make docs-superphenix` | `ATOME-REPORT-01`: full Superphénix multiphysics monograph |
| `export/main_benchmarks.pdf` | `benchmarks/main_benchmarks.typ` | `make docs-bench` | `ATOME-BENCH-01`: M2 CPU vs. L4 / A100 / G4 Blackwell / H100 scaling |
| `export/main_guide.pdf` | `guide/main_guide.typ` | `make docs-guide` | `ATOME-GUIDE-01`: plain-language visual walkthrough of every diagram |
| `export/main_astrid.pdf` | `studies/nuclear/sfr/astrid/report/main_astrid.typ` | `make docs-studies` | ASTRID `CFV` low-void sodium-plenum study & `APOLLO3` gates |
| `export/main_phenix.pdf` | `studies/nuclear/sfr/phenix/report/main_phenix.typ` | `make docs-studies` | Phénix `EOL` `IAEA-TECDOC-1703` natural circulation & `ACLP` flowering |
| `export/main_ebr2.pdf` | `studies/nuclear/sfr/ebr2/report/main_ebr2.typ` | `make docs-studies` | `EBR-II` `SHRT-17` (LOF) & `SHRT-45R` (ULOF) `300 s` transients |
| `export/main_vera.pdf` | `studies/nuclear/pwr/vera/report/main_vera.typ` | `make docs-studies` | CASL `VERA` PWR `P1`–`P5` (`Xyz3dMesh`, `GET` ADF, boron, `W-3`, `.vtu`) |
| `export/main_msre.pdf` | `studies/nuclear/msr/msre/report/main_msre.typ` | `make docs-studies` | ORNL `MSRE` `FLiBe` circulating-precursor `beta_eff` & salt EOS margins |
| `export/main_schwarzschild_bh.pdf` | `studies/astro/black_hole/schwarzschild/report/main_schwarzschild_bh.typ` | `make docs-astro` | Schwarzschild BH (`r_s = 2M`) Woodcock RT, Planck+`asinh` & A100 18K IMAX |
| `export/main_kerr_bh.pdf` | `studies/astro/black_hole/kerr/report/main_kerr_bh.typ` | `make docs-astro` | Rotating Kerr BH (`a* = 0.998`) Kerr–Schild RK4 & Bardeen D-shadow |
| `export/main_galaxy.pdf` | `studies/astro/galaxy/report/main_galaxy.typ` | `make docs-astro` | Z-up N-body spiral & major merger, KDK leapfrog & Barnes-Hut octree |
| `export/main_m35_assimilation.pdf` | `benchmarks/main_m35_assimilation.typ` | `make docs-m35` | Multi-library `C - E` matrix schema & discrete-adjoint `GPT`/`GLLS` assimilation |

---

## Domain-Named Result Folders

| Folder | Contents |
| :--- | :--- |
| `kernel_closures/` | Base kernel contract & nuclear-data closure verification summaries |
| `core_scorecard/` | Superphénix startup, `OECD/NEA` 3-core burnup, and `Phénix` `CRW` scorecards |
| `nodal_cmfd/` | Trigonal-Z Nodal `SP3` convergence, `odCMFD` speedup, and rod-cusping curves |
| `subchannel_zoom/` | Hot-assembly wire-wrapped `546`-subchannel zoom maps and summaries |
| `bepu_synthetic/` | Synthetic coupled steady & `CRW`/`ULOF` transient Wilks `95/95` envelopes |
| `bepu_jeff33/` | Live 22-nuclide `JEFF-3.3` two-sided `95/95` Wilks `BEPU` outputs |
| `pin_cutouts/` | Conformal 3D explicit 7-SA pin-mesh cutout parity maps |
| `benchmarks/results_gpu/g4/v020_paper_closure/` | Stage 5 `v0.2.0` paper-review closure: `5×93` multi-seed BEPU, 2×2 same-mesh `NEM`/`S_N`, and decoupled pin-cutout ablation + `93`-rep UQ |
| `openmc_ce_validation/` | Continuous-energy `OpenMC` `C - E` validation outputs |
| `fullcore_workflows/` | Full-core GPU S-curve, depletion, and transient workflow telemetry |

---

## Key Rules

- **One folder per reactor:** Every reactor model owns its `core_map/`, runnable `model/` crate, domain-named `results/`, and standalone Typst `report/`.
- **Light Git history:** Large binaries (`> 10 MB` HDF5 bundles, OpenMC statepoints, compiled PDFs) live on GitHub Releases with SHA-256 checksums.
- **Independent oracle:** OpenMC runs are stored strictly as an external Monte Carlo reference (`C - E`) to verify `atome-nuclear`.

---

## Documentation

- [**Overview (`doc/OVERVIEW.md`)**](doc/OVERVIEW.md) · [**Runner Guide (`runners/sfr-bench/README.md`)**](runners/sfr-bench/README.md) · [**Studies Index (`studies/README.md`)**](studies/README.md) · [**Architecture Guide (`doc/ARCHITECTURE-GUIDE.md`)**](doc/ARCHITECTURE-GUIDE.md) · [**Campaign Spec (`doc/CAMPAIGN-SPEC.md`)**](doc/CAMPAIGN-SPEC.md) · [**TODO (`doc/TODO.md`)**](doc/TODO.md) · [**Done Milestones (`doc/DONE-MILESTONES.md`)**](doc/DONE-MILESTONES.md) · [**Roadmap (`doc/ROADMAP.md`)**](doc/ROADMAP.md) · [**Validation Thresholds (`doc/ROADMAP-VALIDATION-THRESHOLDS.md`)**](doc/ROADMAP-VALIDATION-THRESHOLDS.md) · [**Security (`SECURITY.md`)**](SECURITY.md) · [**Changelog (`CHANGELOG.md`)**](CHANGELOG.md)

## Companion Repositories

- [`.github`](https://github.com/atome-project/.github) · [`atome-core`](https://github.com/atome-project/atome-core) · [`atome-nuclear`](https://github.com/atome-project/atome-nuclear) · [`atome-ndgen`](https://github.com/atome-project/atome-ndgen) · [`atome-articles`](https://github.com/atome-project/atome-articles) · [`atome-proof-layering`](https://github.com/atome-project/atome-proof-layering) · [`atome-mc`](https://github.com/atome-project/atome-mc)

## Licenses

- **Code and scripts:** MIT License ([`LICENSE`](LICENSE)).
- **Documentation, figures, reports, and non-code assets:** CC-BY 4.0 ([`doc/LICENSE`](doc/LICENSE)).
