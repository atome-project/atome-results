# `atome-sfr-bench` (`runners/sfr-bench`)

CLI and library driver wiring [`atome-core`](https://github.com/atome-project/atome-core) and [`atome-nuclear`](https://github.com/atome-project/atome-nuclear) solver crates to disk I/O, plotting/VTK export, CUDA execution (`--features cuda`), continuous-energy `OpenMC` parity checks, native lattice/burnup studies, dual-oracle dashboards, and multi-library `GLLS` assimilation.

> **Architectural boundary:** `atome-sfr-bench` is the sole outer CLI boundary in `atome-results` permitted to write to `stdout`/`stderr` or perform ad-hoc CLI orchestration; all underlying physics kernels remain pure library crates inside `atome-core` and `atome-nuclear`.

---

## Module Layout

| Path | Role |
| :--- | :--- |
| `src/main.rs` | Global Rayon worker pool (`8 MiB` stack) running `atome_sfr_bench::run()` on a worker thread so nested parallel kernels hit the work-stealing fast path |
| `src/lib.rs` | Top-level subcommand router, global logging flag parsing, and `report-assets` orchestration |
| `src/backend.rs` | Unified `ComputeBackend::Cpu` vs. `--features cuda` dispatch, `GPU_MIN_TOTAL_DOF` routing threshold, and 18-column GPU telemetry |
| `src/precision.rs` | 5-tier resolution & tolerance presets (`fast \| standard \| fine \| ultra \| extreme`) and `precision_config.csv` serialization |
| `src/spx_presets.rs` | Canonical 919-assembly Superphénix core loading presets (`cmp`, `c1d`, `nominal`) and 11-zone orifice channel builder |
| `src/verify/contracts.rs` | Creusot proof & Kani harness inventory plus runtime kernel and nuclear-data bundle validation (`verify-contracts`) |
| `src/demos/` | Self-contained Hex-Z and RZ verification demos (`viz-demo`, `solve-eigen-demo`, `deplete-demo`, `th-demo`, `transient-demo`, `kgh-bench`) |
| `src/benchmarks/` | Full-core Superphénix startup (`spx_core.rs`), OECD/NEA & Phénix scorecards (`scorecard.rs`), Trigonal-Z NEM & odCMFD (`nem_cmfd.rs`), 546-subchannel zoom (`subchannel_th.rs`), Tier 3 explicit pin-mesh cutouts (`pin_cutout.rs`), and 3D 33G depletion/transient drivers (`cpu_drivers.rs`) |
| `src/bepu/` | Batched 33G S-curves, `93`-replica simultaneous two-sided `95/95` Wilks steady & transient BEPU, 80 GB GPU flagship runner (`hero_80gb.rs`), and ATG screening |
| `src/validation/` | `OpenMC 0.15.3` full-core deck generator (`openmc_decks.rs`), CE `C - E` scorecard (`ce_scorecard.rs`), data-vs-solver attribution (`ce_accuracy.rs`), and diagnostics (`ce_diagnostics.rs`) |
| `src/studies_m25.rs` | Reflective/periodic 2D MOC lattice, 6-slice `2D/1D` axial traverse, and `180`-nuclide multi-cycle burnup study (`lattice-burnup-study`) |
| `src/oracle.rs` | Dual-oracle `--oracle openmc\|atome-mc\|dual` flag parser and `N >= 3` consecutive-release `2 sigma` promotion dashboard (`oracle-dashboard`, zero compile-time dependency on `atome-mc`) |
| `src/studies_m35.rs` | Multi-library (`JEFF-3.3`/`4.0`, `ENDF/B-VIII.1`, `JENDL-5`) `C - E` schema and exact CSR discrete-adjoint `GPT` + `GLLS` assimilation (`multilib-glls-study`) |
| `src/gpu/` | Golden CPU-oracle fixture exporter (`oracle.rs`) and `--features cuda` probe, oracle check, full-core benchmark, profiler, and phased suite (`bench.rs`, `profile.rs`, `report.rs`) |
| `tests/` | `atg_physics_prototype.rs` (2 tests), `jfnk_prototype.rs` (1 test), and OxCaml↔Rust `cross_language.rs` (6 tests) |

---

## Peak-RAM & Allocation Invariants

Full-core 33-group 3D benchmarks operate close to workstation RAM and 80 GB GPU VRAM limits, so several hot drivers enforce explicit ownership scoping and flat/reusable buffers:

- **`cpu_drivers.rs` (`deplete-3d-bench`, `transient-3d-bench`):** Caps single-column transient XS caching at `MAX_TRANSIENT_XS_CACHE = 2_048`, calls `xs_prov.clear_cache()` between HFP init and CRW/ULOF legs, averages Bateman CSR matrices in place (`average_bateman_csrs_in_place`), streams history CSVs via `BufWriter`, reuses a single `trial_th` scratch field across Anderson–Picard iterations, and explicitly drops predictor states/fluxes/CSR matrices before corrector solves.
- **`pin_cutout.rs` (`pin-cutout-bench`):** Uses a stack-backed `ONES_64` unity SPH slice for `<= 64`-group bundles, updates 3D cutout temperatures/densities in place (`relax_sa_cell_temps_from_th`), hoists static `mox_specs` out of the Picard loop, streams large parity CSVs through `BufWriter`, and explicitly drops Stage 2 homogenized and Stage 3a adjoint/isothermal operators before allocating Stage 3b coupled Picard operators.
- **`spx_core.rs` (`eval_spx_sector120_parity_pcm`, `spx-bench`):** Scopes the 919-SA full-core `Tri(1)`/`Tri(2)` solve inside an inner block so its mesh, sparsity pattern, and operators drop before constructing the 307-SA `120°` sector mesh; mutates a single `rho_void` vector in place from IC void to total void; borrows `phi_conf1` on step 0 of the S-curve; and drops `xs_conf2` prior to reactivity sweeps.
- **`studies_m35.rs` (`solve_eigen_4x4`):** Factors `P * M = L * U` once onto fixed stack arrays so the 400-step power iteration performs zero heap allocations.

---

## Build & Test Commands

Run from the repository root (`../../`):

```bash
# Unit tests (103 active passing, 7 ignored heavy CPU/GPU timing baselines) & 19 doc-tests
cargo test -p atome-sfr-bench --lib --locked
cargo test -p atome-sfr-bench --doc --locked

# Prototype integration tests (3 passing)
cargo test -p atome-sfr-bench --test atg_physics_prototype --test jfnk_prototype --locked

# Live OxCaml <-> Rust cross-language tests (6/6 passing; requires sibling atome-ndgen)
OPAM_SWITCH=/path/to/oxcaml-switch make test-cross-language

# Feature-gated CUDA compile check (no GPU required)
make cuda-check

# Example offline CLI invocations
make lattice-burnup-study
make multilib-glls-study
make oracle-dashboard ORACLE=dual
```
