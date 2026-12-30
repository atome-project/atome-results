# Implementation TODO — `atome-results` (`dev/0.2.0` → `M35`)

Actionable, milestone-ordered checklist for **`atome-results`** on branch `dev/0.2.0` (`v0.1.0` is tagged on `main` at `83ea365`; `dev/0.2.0` is staged for `v0.2.0` and the multi-day OpenMC pre-publication campaign). Workspace baseline verified green: **11** crates (`atome-sfr-bench` + **7** nuclear + **3** astro models), **86** files / **546** unique 90-col banners (`0 UNSAFE`), **12/12** Typst PDFs, and **0** Cargo/clippy/rustdoc/style/Typst warnings.

For the campaign & study blueprint, see [`CAMPAIGN-SPEC.md`](CAMPAIGN-SPEC.md); for diagrams, see [`ARCHITECTURE-GUIDE.md`](ARCHITECTURE-GUIDE.md); for numeric gates, see [`ROADMAP-VALIDATION-THRESHOLDS.md`](ROADMAP-VALIDATION-THRESHOLDS.md).

---

## Track 0 — `R-0.2a`: `v0.2.0` Pre-Publication Closeout

- [ ] Complete the full 9-state `JEFF-3.3` + `SPH` Superphénix campaign vs VPS continuous-energy `OpenMC 0.15.3`.
- [ ] Populate optional `H100` (`sm_90`) slot in `ATOME-BENCH-01` if available and record live-GPU `cuda-sanitize` / `--fmad=false` timing deltas for `atome-nuclear` Gate 3.
- [ ] Finalize `ATOME-REPORT-01 v3.0` (`0` Typst warnings, 100% prose/table/figure parity) and lock Paper 1 / Paper 2 tables.
- [ ] Upload `> 10 MB` binaries (`bundle.h5`, OpenMC statepoints, compiled PDFs) to GitHub Releases with SHA-256 manifests.
- [ ] After `atome-core 0.2.0` and `atome-nuclear 0.2.0` publish, verify single-repo Colab/VPS execution pulls `crates.io` `0.2.0` without local sibling patches.

---

## Track 1 — `R-M20`: Multi-Reactor Studies (`studies/<family>/<name>/`)

- [x] Literature sprint (offline scaffolding): locked representative specs & APOLLO3/Faure 2019 gates for `ASTRID` (`CFV`), CASL `VERA` 1–5, and `MSRE` (optional `ALFRED` LFR still pending).
- [x] Create `studies/nuclear/sfr/astrid/` (`core_map/`, `model/`, `report/`) and verify nominal/voided/Doppler/rod-worth/safety gates offline (`astrid-model`, `main_astrid.pdf`).
- [x] Create `studies/nuclear/pwr/vera/` consuming `atome-sdk` `features = ["pwr"]` (`vera-model`, `Xyz3dMesh`, `WaterEos`, critical boron search, W-3 DNBR, VTU export test, `main_vera.pdf`).
- [x] Create `studies/nuclear/msr/msre/` consuming `atome-sdk` `features = ["msr"]` (`msre-model`, `RzMesh`, `SaltEos::flibe()`, precursor drift, `main_msre.pdf`).
- [ ] Replace representative synthetic 2G cross sections in `astrid`, `vera`, and `msre` with external `JEFF-3.3` / `OpenMC` CE reference archive runs (and optional `studies/lfr/`).

---

## Track 2 — `R-M25`: Native 2D/1D Lattice & Multi-Cycle Burnup Parity

- [x] Add native 2D/1D lattice & multi-cycle 180-nuclide burnup runner (`atome-sfr-bench lattice-burnup-study`, `make lattice-burnup-study`) emitting `lattice_2d1d_summary.csv` and `multicycle_180_summary.csv` with APOLLO3 (Faure 2019 / Guasch 2023) citation columns.
- [ ] Benchmark native 2D/1D lattice solver against external `OpenMC` CE reference runs on `superphenix`, `astrid`, and `vera` (`<= 25 pcm`, pin RMS `<= 0.5%`).
- [ ] Publish hardware-stated lattice timing comparisons vs external APOLLO3 baselines (Faure 2019, Guasch 2023).
- [ ] Validate multi-cycle heavy-metal & fission-product inventories against external full-cycle reference datasets.

---

## Track 3 — `R-M30`: Dual-Oracle (`atome-mc`), `NJOY`-Free Parity & `EBR-II`

- [x] Add `--oracle openmc|atome-mc|dual` runner switch and combined-`2 sigma` divergence dashboard across `N >= 3` consecutive releases (`atome-sfr-bench oracle-dashboard`, `make oracle-dashboard`; emits `dual_oracle_dashboard.csv` and `dual_oracle_promotion_gate.csv`).
- [x] Add automated `NJOY`-free parity check script (`scripts/check_njoy_free_parity.sh`, `make check-njoy-free-parity`, `< 10 pcm` default gate; `--dry-run` self-check verified).
- [x] Add `studies/nuclear/sfr/ebr2/` (`SHRT-17` and `SHRT-45R` `300 s` transients via `PlantLoopSolver` + `evaluate_core_mechanics`, `ebr2-model`, `main_ebr2.pdf`) and `studies/nuclear/sfr/phenix/` (`IAEA-TECDOC-1703` & `ACLP` natural circulation, `phenix-model`, `main_phenix.pdf`).
- [x] Sync `atome-ndgen` `M11` package rename (`atome_service_a` → `atome-ndgen`) across `cross_language.rs` (`6/6` passing), `bench_1968.sh`, `colab.sh`, and `guide/main_guide.typ` (keeping `ATOME_SERVICE_A_BIN` fallback in shell scripts/tests).
- [ ] Close remaining `NJOY`-free vs `NJOY2016` reactivity gap (`v8b` reached `+22.9 pcm` on 3D 919-SA Superphénix; target `< 10 pcm`) and run live dual-oracle promotion against external `OpenMC` / `atome-mc` campaign outputs.

---

## Track 4 — `R-M35`: Multi-Library Compendium & Data Assimilation

- [x] Add multi-library `C - E` & exact CSR discrete-adjoint `GPT` / `GLLS` assimilation runner (`atome-sfr-bench multilib-glls-study`, `make multilib-glls-study`) and standalone Typst report (`benchmarks/main_m35_assimilation.typ`, `make docs-m35`).
- [ ] Populate side-by-side `C - E` matrices with external `JEFF-3.3`, `JEFF-4.0`, `ENDF/B-VIII.1`, and `JENDL-5` archive evaluations.
- [ ] Publish live-archive prior/posterior `GLLS` uncertainty reductions and automated GitHub Releases milestone PDFs.

---

## Track 5 — `R-ASTRO`: Astrophysics Studies (`studies/astro/`)

- [x] Create `studies/astro/black_hole/schwarzschild/` (`schwarzschild-bh-model`, `main_schwarzschild_bh.pdf`, live A100-SXM4-80GB 18K True IMAX & v5 unclamped Planck + Lupton `asinh`).
- [x] Create `studies/astro/black_hole/kerr/` (`kerr-bh-model`, `main_kerr_bh.pdf`, outgoing Kerr–Schild RK4, Bardeen D-shadow & `0`-ULP `grrt_kerr.cu` parity).
- [x] Create `studies/astro/galaxy/` (`galaxy-nbody-model`, `main_galaxy.pdf`, Z-up spiral & major merger, KDK leapfrog, Barnes-Hut octree & `0`-ULP direct parity).
- [ ] Add `studies/astro/neutron_star/` — TOV hydrostatic equilibrium + nuclear-matter EOS (`M(R)` curve), self-lensed millisecond pulsar polar hotspots (`R ≈ 2.5 r_s`), and X-ray pulse profiles vs **NICER** (Bogdanov et al. 2019).
- [ ] Add `studies/astro/star/` — 1D hydrostatic stellar structure (polytrope → Henyey solver) + CRAM-16 fusion network (pp-chain, CNO, triple-$\alpha$) vs **MESA**, feeding 3D Woodcock GPU RT (`atome-mc-cuda`) for **Neckel & Labs** solar limb darkening, granulation, and coronal loops/flares.
- [ ] Add `studies/astro/supernova/` — homologously expanding radioactive ejecta ($^{56}\text{Ni}\!\to\!{}^{56}\text{Co}\!\to\!{}^{56}\text{Fe}$ / r-process decay + GPU MC photon packets on `atome-mc-cuda`), W7 light curves & P-Cygni spectra vs **TARDIS / SuperNu / SEDONA**.
- [ ] Add `studies/astro/tde/` — 3D SPH polytrope star shredded by rotating Kerr BH ($r_p < r_t = R_\star(M_{\text{BH}}/M_\star)^{1/3}$, $t^{-5/3}$ fallback rate), ray-tracing the shock-heated tidal stream & newborn accretion disk via `grrt_kerr.cu`.
- [ ] Add `studies/astro/black_hole/plunge/` — horizon-crossing ingoing Kerr–Schild plunge (`r → 0.05 M`), timelike geodesic camera + parallel-transported tetrad + Lorentz aberration boost, 360° equirectangular VR + Gaia/Milky Way sky map + time-advected disk, and spatial 360° MP4 (`NASA SVS #14576`-grade).
- [ ] Expand `studies/astro/galaxy/` to the full Hubble morphology suite (generalize `HubbleScene` in `atome-astro-galaxy/src/hubble.rs`):
  - **Tier 1:** Barred Spiral (`SBa`–`SBc`, emergent $m=2$ bar, Ostriker–Peebles $T/|W| > 0.14$ & $\Omega_p$), Giant Elliptical (`E0`–`E7` / M87 / Cen-A, triaxial Hernquist/Sérsic $n=4$ Jeans equilibrium + GC swarm), and Collisional Ring (`Cartwheel`, bull's-eye intruder, Lynds & Toomre 1976 wave speed).
  - **Tier 2:** Lenticular (`S0` / Sombrero M104, `B/T ≈ 0.5–0.7`, high-$Q$ disk + sharp equatorial dust lane) and Irregular / Dwarf Starburst (`Irr` / LMC / M82, DM-dominated companion or post-SPH gas/outflows).
  - **Tier 3:** Lensed Galaxy Cluster (`BCG` + `E`/`S0`/`SB`) coupling `atome-astro-galaxy` with `atome-astro-rt`'s `SisHaloLens` / `CosmicFilamentMedium` for Einstein arcs.

---

## Parallel-Work Synchronization Matrix

| Parallel Repo | Blocking? | Hand-Off Point |
| :--- | :---: | :--- |
| `atome-core` | **No** | `0.1.0` publish enables patch-free Colab/VPS runs; `C-M20b` powers `vera` VTU export |
| `atome-nuclear` | **No** | Live-GPU Gate 3 sign-off; `N-M20c` powers `vera` / `msre` studies |
| `atome-ndgen` | **No** | `M11` package rename synced (`atome-ndgen 0.1.0`); `ND-4` live `< 10 pcm` bundle parity pending external `JEFF-3.3` + `NJOY2016` |
| `atome-mc` | **No** | `MC-4` / `MC-7`: Tier 1 fixtures & live dual-oracle promotion data feeds `oracle-dashboard` |
| `atome-astro` | **No** | `0.2.0` powers `studies/astro/{black_hole/{schwarzschild,kerr},galaxy}/`; future `6A` star & plunge engines feed `Track 5` |