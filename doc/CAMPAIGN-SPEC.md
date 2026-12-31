# Campaign, Multi-Reactor & Dual-Oracle Spec — `atome-results`

Concrete execution specification for **`R-0.2a` (Sunday `M11` closeout & `v0.1.0` publication)**, **`M20` multi-reactor studies**, and **dual-oracle (`atome-mc`) + `NJOY`-free (`atome-ndgen`)** integration on branch `dev/0.2.0` (`7` workspace crates, `9/9` Typst PDFs with `0` warnings, `6/6` OxCaml↔Rust `cross_language` tests, `0` Cargo/clippy/rustdoc warnings).

For the actionable checklist, see [`TODO.md`](TODO.md). For numeric pass/fail gates, see [`ROADMAP-VALIDATION-THRESHOLDS.md`](ROADMAP-VALIDATION-THRESHOLDS.md).

---

## 1. Sunday `M11` Campaign & `v0.1.0` Closeout (`R-0.2a`)

1. **Superphénix `JEFF-3.3` + `SPH` 9-State Validation:**
   - Run `CMP`, `C1D`, and `Nominal` cores (plus voided, Doppler, rod-worth, and pin-cutout states) against multi-seed VPS continuous-energy `OpenMC 0.15.3` using the 22/23-nuclide `JEFF-3.3` + `SPH` bundle.
   - Verify every `M10` gate in [`ROADMAP-VALIDATION-THRESHOLDS.md`](ROADMAP-VALIDATION-THRESHOLDS.md) (`<= 32 / 15 pcm`, void `<= 47 pcm`, Doppler `<= 3% / 4%`, rod worth `<= 1.8%`, assembly power mean `<= 0.6%` fissile).
2. **Live-GPU Scorecard & `atome-nuclear` Gate 3 Sign-Off:**
   - Populate/confirm `G4 Blackwell`, `A100 80 GB`, `L4`, and optional `H100` (`sm_90`) columns in `ATOME-BENCH-01`.
   - Record `make cuda-sanitize` (`memcheck`/`racecheck`/`initcheck`) and NVRTC `--fmad=false` timing/parity deltas feeding `atome-nuclear`'s Gate 3 checkbox.
3. **Report Lock & Release Archives:**
   - Finalize `ATOME-REPORT-01 v3.0` (`studies/nuclear/sfr/superphenix/report/main_superphenix.typ`) and lock Paper 1 / Paper 2 numeric tables (`0` Typst warnings, 100% prose/table/figure parity).
   - Upload large binary archives (`> 10 MB`: `bundle.h5`, OpenMC `statepoint.*.h5`, compiled PDFs) to GitHub Releases with SHA-256 manifests; keep shallow clone `< 50 MB`.
4. **Post-`0.1.0` `crates.io` Transition:**
   - Once `atome-core 0.1.0` and `atome-nuclear 0.1.0` publish, remove reliance on `.cargo/config.toml` sibling patches for Colab/VPS runs so single-repo runs pull published `0.1.0` crates directly.

---

## 2. `M20` (`v0.4.0`) — New Reactor Studies Blueprint (`R-M20`)

Every new study follows [`../studies/README.md`](../studies/README.md) (`core_map/`, `model/`, `results/`, `report/`) and consumes `atome-sdk` with the matching feature flag:

| Study Path | Family Feature | Core / Benchmark | Primary Reference Gates | Status |
| :--- | :--- | :--- | :--- | :--- |
| `studies/nuclear/sfr/astrid/` | `sfr` | Low-void `CFV` axially heterogeneous sodium core (upper sodium plenum) | APOLLO3 vs `TRIPOLI-4` (Faure 2019): `<= 32 / 15 pcm`, void `<= 47 pcm`, fissile mean `<= 0.6%` | Offline model + `main_astrid.pdf` complete; external CE pending |
| `studies/nuclear/pwr/vera/` | `pwr` | CASL `VERA` PWR progression benchmarks 1–5 (`Xyz3dMesh`, `WaterEos`, boron search) | `<= 100 pcm` / `±1–2%` power map (tightened after literature sprint) | Offline model + `main_vera.pdf` complete; external CE pending |
| `studies/nuclear/msr/msre/` | `msr` | Molten-Salt Reactor Experiment (`SaltEos`) | `<= 100 pcm` / `±1–2%` (tightened after literature sprint) | Offline model + `main_msre.pdf` complete; external CE pending |
| `studies/lfr/` *(optional)* | `lfr` | `ALFRED` / `MYRRHA` lead-cooled fast reactor | `<= 100 pcm` / `±1–2%` (tightened after literature sprint) | Planned |

---

## 3. Dual-Oracle (`atome-mc`) & `NJOY`-Free (`atome-ndgen`) Integration (`R-M30`)

1. **Dual-Oracle Runner Contract (`--oracle openmc|atome-mc|dual`):**
   - Keep `OpenMC CE` as default outside validated envelopes and as a permanent spot-check anchor alongside `ICSBEP` experiments.
   - Shadow-mode comparison and promotion gate implemented via `atome-sfr-bench oracle-dashboard` (`make oracle-dashboard`), computing combined `2 sigma` divergence (`|k_atome_mc - k_openmc| / sqrt(sigma_1^2 + sigma_2^2)`) across `N >= 3` consecutive releases per domain before promoting `--oracle atome-mc` (`atome-mc` `MC-7`). Live campaign promotion data remains pending.
2. **`NJOY`-Free Bundle Parity Check (`atome-ndgen` `ND-4`):**
   - Automated checker implemented in `scripts/check_njoy_free_parity.sh` (`make check-njoy-free-parity`, `--dry-run` verified) comparing native `atome-ndgen` (`--no-njoy`) bundles against legacy `NJOY2016` bundles (**`< 10 pcm`** reactivity parity gate). Live `JEFF-3.3` bundle run remains pending.
3. **Whole-Plant Transients (`studies/nuclear/sfr/ebr2/` & `studies/nuclear/sfr/phenix/`):**
   - Offline `SHRT-17` and `SHRT-45R` `300 s` transient models (`ebr2-model`, `main_ebr2.pdf`) and `IAEA-TECDOC-1703` Phénix natural circulation (`phenix-model`, `main_phenix.pdf`) are complete. External transient archive comparisons and live `95/95` Wilks campaigns remain pending.

---

## 4. `M25` Lattice/Burnup & `M35` Multi-Library `GLLS` Offline Harnesses (`R-M25` / `R-M35`)

- `atome-sfr-bench lattice-burnup-study` (`make lattice-burnup-study`): native 2D MOC lattice, 6-slice `2D/1D` axial traverse, and multi-cycle `180`-nuclide burnup CSV harness with APOLLO3 (Faure 2019 / Guasch 2023) citation columns; external `OpenMC` CE archive runs pending.
- `atome-sfr-bench multilib-glls-study` (`make multilib-glls-study`) and `benchmarks/main_m35_assimilation.typ` (`make docs-m35`): exact CSR discrete-adjoint `GPT` / `GLLS` assimilation harness across `JEFF-3.3`, `JEFF-4.0`, `ENDF/B-VIII.1`, and `JENDL-5` slots; external nuclear-data archive evaluations pending.
