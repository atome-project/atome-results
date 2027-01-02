# Done Milestones — `atome-results`

Validation suites, core maps, hardware scorecards, and Typst monographs for **`M0`–`M9`**, **`M15`**, and the completed **`M10`** GPU/`JEFF-3.3` baseline are archived inside **`atome-results`** (**`v0.1.0`**). The multi-seed VPS `OpenMC` CE campaign and optional `H100` hardware slot are tracked under **`v0.2.0` (`M11`)**.

For upcoming studies (`M20`–`M35`), see [ROADMAP.md](ROADMAP.md). For release versions, see [CHANGELOG.md](../CHANGELOG.md).

---

## Summary of Completed Studies & Tooling

### Monographs, Templates & Classic Benchmarks
- Published `ATOME-REPORT-01` (`studies/nuclear/sfr/superphenix/report/atome-study-superphenix.typ`, rebuilt at `v0.2.0` / `31 pp.` with `0` warnings strictly from curated summary CSVs/SVGs of the verified public Drive `CPU 10/10` + `GPU Blackwell G4 16/16` runs in `studies/nuclear/sfr/superphenix/results/v0.2.0/`), `ATOME-BENCH-01` (`benchmarks/atome-bench-01-benchmarks.typ`), and `ATOME-GUIDE-01` (`guide/atome-guide-01-handbook.typ`) with shared `templates/`.
- Archived `O(h^2)` convergence plots, discrete adjoint parity, fuel-cycle depletion, sodium TH balances, `PCQM` vs. `BDF-2` rod-ejection kinetics, and `KGH` feedbacks.

### Superphénix 919-SA Core, `OECD/NEA` & `Phénix` (`core_scorecard/`)
- Validated `studies/nuclear/sfr/superphenix/core_map/superphenix_919.json` against the 8-zone `CMP` commissioning core (Garcia et al., 2019), supporting `C1D` and `Nominal` variants.
- Added `OECD/NEA` 3-core burnup (Oxide, Carbide, Metallic) and `Phénix` end-of-life control-rod withdrawal benchmarks.

### Nodal Accuracy, `odCMFD` Speedup & Subchannel Zoom (`nodal_cmfd/`, `subchannel_zoom/`)
- Archived Trigonal-Z Nodal `SP3` convergence, `1G`/`2G-odCMFD` speedups, partial-rod cusping elimination, and 7-SA `546`-subchannel hot-assembly temperature maps.

### Cross-GPU Scaling Scorecard (`benchmarks/results_gpu/`, `ATOME-BENCH-01`)
- **`G4 Blackwell` (`sm_120`):** `0.759 s` full-core `33G` `SP3` (`0.749 s` micro), `72.72`/`61.37 GiB` Hero `N=93` (`319.7`/`115.6 s`), `4.00e-15` `k_eff` CPU-oracle parity.
- **`A100-SXM4-80GB` (`sm_80`):** `1.76 s` `33G` `SP3` (`33.1×` speedup), `72.15`/`61.34 GiB` live 80 GB Hero `N=93` (`0/93` failed), `18.57 s` `SingleBatch` S-curve (`2.20×`), `115.64 s` `deplete-3d` (`<= 120 s`).
- **`L4` (`sm_89`):** `2.65 s` `33G` `SP3` (`97.6%` peak BW).
- **`H100` (`sm_90`):** pending hardware availability.

### Live `JEFF-3.3` `BEPU` & Explicit Pin Cutouts (`bepu_jeff33/`, `pin_cutouts/`)
- Completed **`93`-replica simultaneous two-sided `95/95` Wilks i.i.d. SRS** live `22`-nuclide `JEFF-3.3` campaigns (`G4` and `A100`, `sigma(k_hot) = 825.8 pcm` on `G4`).
- Completed conformal Tier 3 7-SA explicit pin-mesh cutouts around `Ring-4 SCP` and `Outer SCP + DIMEP` clusters on live `33G` `JEFF-3.3`.

### M15 (`v0.1.0`) — Multi-Repo Split & Domain-Descriptive Layout
- Organized reactor studies under `studies/<family>/<name>/` (now **7 workspace crates**: `atome-sfr-bench` plus **6 runnable study models** `superphenix-model`, `astrid-model`, `phenix-model`, `ebr2-model`, `vera-model`, and `msre-model`; guide: `studies/README.md`), alongside `benchmarks/`, `guide/`, `templates/`, and `scripts/`.
- Renamed all `235` milestone-coded result directories/files (`m0_m1`, `m7a_*`, `m7b_*`, `m8a_*`, `m8b_*`, `m8c_*`, `m9_*`, `m10_*`) to physics-domain names (`kernel_closures/`, `core_scorecard/`, `nodal_cmfd/`, `subchannel_zoom/`, `bepu_synthetic/`, `bepu_jeff33/`, `pin_cutouts/`, `openmc_ce_validation/`, `fullcore_workflows/`).
- Verified standalone compilation of all **9/9 Typst PDFs** (`make docs`, `0` warnings), `109` active workspace unit tests (`7` ignored timing baselines), `33` doc-tests, `3` prototype integration tests, `6/6` OxCaml↔Rust `cross_language` tests, `72` files / `507` unique 90-col banners (`0 UNSAFE`), and `0` Cargo/clippy/rustdoc/style warnings (`make check-all`).

---

- **Next Milestones (`M20`–`M35`):** [ROADMAP.md](ROADMAP.md)
- **Release Versions (`0.1.0`–`1.0.0`):** [CHANGELOG.md](../CHANGELOG.md)
