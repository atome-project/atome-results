# Validation Thresholds — `atome-results`

These are the concrete numeric pass/fail gates required before closing each milestone in [ROADMAP.md](ROADMAP.md).

**Accuracy rule:** every accuracy gate is the same as, or tighter than, the best result APOLLO3 (CEA's reference deterministic code) has published for the same quantity on a comparable core. Each such row cites that result. Unless stated otherwise, the reference is APOLLO3's `AP3–SFR–2019` scheme on the low-void ASTRID (`CFV`) core against `TRIPOLI-4` Monte Carlo (Faure, PhD thesis, Aix-Marseille, 2019). Where no APOLLO3 result has been found yet for a quantity or reactor type, the milestone's literature sprint must find one, and the gate is tightened to it.

**Quick glossary of terms:**
- **`C - E`:** Calculated minus Experimental (or Reference) difference, measuring how close our solver matches real data or OpenMC.
- **OpenMC CE:** Continuous-energy OpenMC Monte Carlo simulation, used purely as an independent external reference.
- **pcm:** Per cent mille (`1e-5` reactivity), a standard unit for small reactivity differences.
- **RMS:** Root-mean-square error across all assemblies or fuel pins.

---

## M10 — Superphénix Full `JEFF-3.3` Validation

| Check | Pass Threshold |
| :--- | :--- |
| Superphénix reactivity vs. OpenMC CE | `<= 32 pcm` nominal, `<= 15 pcm` sodium-voided (APOLLO3: `-32` / `+15 pcm`, Table 5.4) |
| Superphénix sodium void worth vs. OpenMC CE | `<= 47 pcm` and `<= 2.6%` (APOLLO3: `+47 pcm` on `-1,780 pcm`, Table 5.4) |
| Superphénix Doppler constants vs. OpenMC CE | `<= 3%` fissile, `<= 4%` fertile (APOLLO3: `+3%` / `+4%`, Table 5.13) |
| Superphénix control rod bank worth vs. OpenMC CE | `<= 1.8%` (APOLLO3 with explicit absorber pins: `+1.8%`, Table 5.10) |
| Superphénix assembly power map vs. OpenMC CE | Within `±1%` on every assembly, and mean `<= 0.6%` over fissile assemblies (APOLLO3: fissile mean `0.6%`, max `2.1%`; fertile mean `2%`, max `5.7%`, Table 5.5) |
| Location of the power peak | Same assembly and axial cell as OpenMC CE (APOLLO3: same cell as `TRIPOLI-4`, Ch. 5) |
| Superphénix pin power map vs. OpenMC CE | Within `±2–3%` (no APOLLO3 full-core pin-power result in the references) |
| Cross-hardware benchmark scorecard (`L4`, `A100`, `G4`, `H100`, `M2 CPU`) | All hardware slots populated and M10 speed gates green |
| `ATOME-REPORT-01 v0.2.0` monograph build | Compiles with zero warnings and 100% prose/table/figure data parity |

## M15 — Multi-Repo Restructuring & Artifact Hygiene

| Check | Pass Threshold |
| :--- | :--- |
| Repository clone size | Shallow clone `< 50 MB` (binaries `> 10 MB` hosted on GitHub Releases with SHA-256 checksums) |
| Reproducibility via `atome-sdk` | `make check-all` verifies all 7 workspace crates (`109` active unit, `21` doc, `3` prototype tests + 6 study binaries) and compiles all 9 Typst PDFs cleanly with `0` warnings in CI |

## M20 — Expand Validation to Water, Lead, and Molten-Salt Reactors

| Check | Pass Threshold |
| :--- | :--- |
| `studies/nuclear/sfr/astrid/` reactivity and sodium void worth vs. OpenMC CE | `<= 32 pcm` nominal, `<= 15 pcm` voided; void worth `<= 47 pcm` and `<= 2.6%` (APOLLO3 on the same core type, Table 5.4) |
| `studies/nuclear/sfr/astrid/` fission-rate map vs. OpenMC CE | Fissile zones: mean `<= 0.6%`, max `<= 2.1%`; fertile zones: mean `<= 2%`, max `<= 5.7%` (APOLLO3, Table 5.5) |
| `studies/nuclear/sfr/astrid/` control rod worth and Doppler constants vs. OpenMC CE | Rod worth `<= 1.8%`; Doppler `<= 3%` fissile, `<= 4%` fertile (APOLLO3, Tables 5.10 and 5.13) |
| `studies/nuclear/pwr/vera/` and `studies/nuclear/msr/msre/`/`studies/lfr/` reactivity vs. OpenMC CE | Within `±100 pcm` until the literature sprint finds APOLLO3's published value for that reactor type; then that value or tighter |
| `studies/nuclear/pwr/vera/` and `studies/nuclear/msr/msre/`/`studies/lfr/` assembly power maps vs. OpenMC CE | Within `±1–2%`, with the same APOLLO3 tightening rule |
| Solver independence | Standalone Typst reports published with zero edits needed inside `atome-core` |

## M25 — Self-Contained Lattice & Multi-Cycle Burnup Validation

| Check | Pass Threshold |
| :--- | :--- |
| Native 2D/1D lattice runs vs. OpenMC-assisted runs (`studies/nuclear/sfr/superphenix/`, `studies/nuclear/pwr/vera/` & `studies/nuclear/sfr/astrid/`) | `<= 25 pcm` reactivity and `<= 0.5%` pin power RMS |
| `studies/nuclear/sfr/astrid/` with native 2D/1D cross sections vs. OpenMC CE | Every M20 `studies/nuclear/sfr/astrid/` gate still met (those are APOLLO3's results with the same kind of scheme: 2D/1D plus reflector traverse) |
| Lattice-step timing table | Published next to the APOLLO3 baselines (Faure 2019, Guasch 2023) with hardware stated |
| Multi-cycle end-of-cycle inventories vs. OpenMC depletion | Fissile zones: major actinides `<= 0.2%`, minor actinides `<= 0.7%`, fission products `<= 0.7%`; fertile zones: major actinides `<= 1%`, minor actinides `<= 1.4%`, fission products `<= 4.4%` (APOLLO3 2D/1D after 1,080 EFPD for Pu-239, Np-237 and Cs-133, Table 5.12) |

## M30 — Whole-Plant Transient & Zero-Fortran Parity Compendium

| Check | Pass Threshold |
| :--- | :--- |
| Zero-Fortran `atome-ndgen` vs. `NJOY2016` across all reactor suites | `< 10 pcm` core-level reactivity parity |
| Zero-Fortran / zero-OpenMC production chain | Passes end-to-end on all supported reactors with GPU 95/95 safety envelopes; OpenMC regression remains green in CI |

## M35 — Multi-Library Compendium & Data Assimilation

| Check | Pass Threshold |
| :--- | :--- |
| Multi-library & assimilated release (`JEFF-3.3`, `JEFF-4.0`, `ENDF/B-VIII.1`, `JENDL-5`) | Tagged release automatically publishes updated PDFs, prior/posterior biases, 95/95 uncertainty bounds, and SHA-256 manifests |
