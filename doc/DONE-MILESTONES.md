# Done Milestones — `atome-results`

The benchmark suites, core maps, and technical reports for Milestones **`M0` through `M9`** are already implemented and verified in the prototype repository (`data/`, `docs/`, and `export/`). They will migrate cleanly into **`atome-results`** at Milestone `M15` (`v0.2.0`).

For upcoming validation studies (`M10` to `M35`), see [ROADMAP.md](ROADMAP.md). For release versions, see [CHANGELOG.md](../CHANGELOG.md).

---

## Summary of Completed Validation & Reporting Milestones (`M0`–`M9`)

### M0 — Monograph Templates & Formal Specifications
- Created the shared Typst layout and published the continuous physics specification (`ATOME-SPEC-01`) and numerical methods specification (`ATOME-SPEC-02`), alongside `ATOME-GUIDE-01` for plain-language walkthroughs.

### M2–M6 — Solver Verification & Classic Benchmark Suites
- Archived mesh refinement (`O(h^2)`) convergence plots, discrete adjoint parity tables, fuel-cycle depletion curves, sodium thermal-hydraulics balances, super-prompt-critical rod-ejection comparisons (`PCQM` vs. `BDF-2`), and Superphénix stationary feedback coefficients (`KGH`).

### M7a — Real Superphénix `CMP` Core Map & Benchmark Suite
- Corrected `superphenix_919.json` to match the real 8-zone, 919-assembly **Superphénix `CMP` commissioning core** (Garcia et al., 2019), including the 6-rod inner Ring-4 curtain, 15-rod outer curtain paired with 15 outer `DIMEP` diluents, 3 central `DIMEP` diluents, 3 `SAC` backup rods, and 3 protruding neutron guides (`C1D` and `Nominal` variants supported).
- Added the `OECD/NEA` 3-core burnup study (Oxide, Carbide, Metallic) and `Phénix` end-of-life control-rod withdrawal benchmark.

### M7b — Nodal Accuracy, `odCMFD` Speedup & Rod S-Curve Plots
- Published Trigonal-Z Nodal `SP3` vs. fine-mesh reference tables, `1G`/`2G-odCMFD` speedup charts, and smooth partial-rod `SCP` bank worth curves.

### M8a — Hot-Assembly Pin & Subchannel Temperature Maps
- Archived pin-by-pin fuel, clad, and sodium temperature distributions across the 7 hottest assemblies (`546` subchannels each), confirming exact `120°` rotational symmetry across triplets.

### M8b — Cross-GPU Scaling Scorecard (`ATOME-BENCH-01`)
- Measured CUDA performance across `L4`, `A100`, and `G4 Blackwell` (`sm_120`), reaching **`0.933 s`** for the 220,560-cell 33-group core solve, **`4.46 s`** for full coupled 117,493-pin / 237,318-subchannel TH (`4,442 MiB` VRAM, `1,281 GB/s` kernel bandwidth), and passing **10/10 CPU-oracle parity gates**.

### M8c — 95/95 Uncertainty Envelopes & First Live `JEFF-3.3` GPU Run
- Published 59-replica Wilks `95/95` steady-state envelopes, `100 s` `CRW` and `ULOF` transient fan charts, and Spearman sensitivity rankings.
- Completed the first live `JEFF-3.3` Schema `2.0.0` `Extreme` GPU campaign on `NVIDIA A100-SXM4-80GB` (`59/59` replicas passing, `sigma(k_hot) = 733.2 pcm`, `sigma(rho_hot) = 526.1 pcm`).

### M9 — Live `A100` 33-Group `JEFF-3.3` Tier 3 Cutouts & `ATOME-REPORT-01 v2.0`
- Completed full-precision Tier 3 7-assembly pin-mesh cutouts around `Ring-4 SCP` and `Outer SCP + DIMEP` clusters on live `33G` `JEFF-3.3` (`2.49%` / `3.51%` pin RMS vs. OpenMC form factors, exact energy conservation on radial pin-power plots).
- Compiled and locked `ATOME-REPORT-01 v2.0` (`main_results.pdf`), `ATOME-BENCH-01`, and `ATOME-GUIDE-01`.

---

- **Next Milestones (`M10`–`M35`):** [ROADMAP.md](ROADMAP.md)
- **Release Versions (`0.1.0`–`1.0.0`):** [CHANGELOG.md](../CHANGELOG.md)
