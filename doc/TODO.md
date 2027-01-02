# Implementation TODO — `atome-results` (`dev/0.2.0` → `M35`)

Open items for **`atome-results`** on branch `dev/0.2.0` (`v0.1.0` tagged on `main` at `83ea365`). Workspace: **14** crates (`atome-sfr-bench`, `atome-study-cli`, **8** nuclear models incl. `mc-model`, **4** astro models incl. `stars-model`).

For campaign specs, see [`CAMPAIGN-SPEC.md`](CAMPAIGN-SPEC.md); for diagrams, see [`ARCHITECTURE-GUIDE.md`](ARCHITECTURE-GUIDE.md); for numeric gates, see [`ROADMAP-VALIDATION-THRESHOLDS.md`](ROADMAP-VALIDATION-THRESHOLDS.md).

---

## Completed Baseline (`0.2.0`)

- **Studies & reports:** `superphenix`, `astrid`, `ebr2`, `phenix`, `beavrs`, `vera`, `msre`, `mc-model`, `schwarzschild`, `kerr`, `galaxy` (with Hubble morphologies), and `stars` (`Track E`: TOV, NICER, Neckel & Labs, W7, CRAM-16) — all emitting SHA-256 oracle CSVs and Typst PDFs.
- **Runners & shared CLI:** `atome-study-cli` unified error/logging/JSON-config/CLI harness across all 12 study models and `atome-sfr-bench`; `lattice-burnup-study` (`M25`), `oracle-dashboard` (`M30`), `check_njoy_free_parity.sh`, `multilib-glls-study` (`M35`).
- **Benchmarks archived:**
  - Apple M2 CPU Pass 3 PMU baseline (`15/15` threshold rows PASS).
  - NVIDIA L4 (`sm_89`) Pass 2 GPU microbench + NCU counters (`benchmarks/results_gpu/l4/microbench_v020/`, `234/234` `0/0 B` spill, `47`-file `SHA256SUMS`).
  - Blackwell `G4` `sm_120` hero & NCU counters + VPS `9`-state OpenMC `0.15.3` CE baseline (`3.02B` histories).
- **Scorecard:** `PASS=26  FAIL=0  G4-RERUN=0  EXTERNAL=1  DEFERRED=1`.

---

## Remaining Open Items

### Release & External Campaigns
- [ ] Complete remaining `9`-state `JEFF-3.3` + `SPH` Superphénix parity closeout vs `OpenMC 0.15.3` and close `< 10 pcm` `NJOY`-free reactivity gap (`v8b` at `+22.9 pcm`).
- [ ] **Re-inspect Superphénix ±32 pcm criticality gates after fresh v0.2.0 full CPU + GPU runs:** Audit the Tri(1) -> Tri(2) SP3 NEM shift (-1.1 / -9.7 / +10.9 pcm vs. -44.7 / -87.2 / -17.4 pcm), run Level 3 DGFEM-P1 S_N S_4 P_3 (Tri(2) x 40L) on C1D and Nominal (matching CMP's -0.17 pcm), and update Paper 1 Tables 9–10 and §5.2/§6 once confirmed.
- [x] Finalize `ATOME-REPORT-01 v0.2.0` (`31 pp.`, `0` warnings, strictly backed by curated summary CSVs/SVGs of the verified public Drive `CPU 10/10` + `GPU Blackwell G4 16/16` runs in `studies/nuclear/sfr/superphenix/results/v0.2.0/`; full raw outputs stay on Drive).
- [ ] Lock Paper 1 / Paper 2 tables and refresh `> 10 MB` binaries / compiled PDFs (`atome-study-superphenix.pdf`, `atome-study-mc.pdf`, `bundle.h5`, OpenMC statepoints) on GitHub Releases with SHA-256 manifests.
- [ ] After `atome-core 0.2.0` and `atome-nuclear 0.2.0` publish, verify single-repo Colab/VPS execution pulls `crates.io` `0.2.0` without sibling patches.

### Multi-Reactor & Multi-Library External Data (`M20`–`M35`)
- [ ] Replace representative synthetic 2G cross sections in `astrid`, `vera`, and `msre` with external `JEFF-3.3` / `OpenMC` CE archive runs (plus optional `studies/lfr/`).
- [ ] Benchmark native `2D/1D` lattice solver against external `OpenMC` CE runs (`<= 25 pcm`, pin RMS `<= 0.5%`), publish APOLLO3 timing comparisons, and validate full-cycle burnup inventories.
- [ ] Run live dual-oracle promotion (`N >= 3` releases, `<= 2 sigma`) and populate side-by-side `JEFF-3.3` / `JEFF-4.0` / `ENDF/B-VIII.1` / `JENDL-5` `C - E` & `GLLS` matrices.
- [ ] Run head-to-head GPU deterministic transport metric comparison against NuDEAL (arXiv:2607.01591) on shared public benchmarks (C5G7, ABTR, MSRE): eigenvalue error, pin/assembly power RMS, VRAM footprint, and single-GPU wall-clock runtime.

### Future Astrophysics Studies
- [ ] Optional standalone study crates for `studies/astro/neutron_star/`, `supernova/`, `tde/`, and `black_hole/plunge/` (engines already implemented in `atome-astro-stars` / `atome-astro-rt` and exercised by `stars-model`).

### Security Hardening (`v0.2.1` / `v0.3.0` — deferred during `v0.2.0` code freeze)
- [ ] **Replace predictable `/tmp/atome_ptx_cache` default (`atome-sfr-bench`, Finding 2):** In `runners/sfr-bench/src/gpu/report.rs` (`run_report_assets_gpu_impl`) and `runners/sfr-bench/src/gpu/bench.rs` (`ptx_cache_dir_from_opt`), default to a user-private cache directory (`$XDG_CACHE_HOME/atome/ptx_cache` or `$HOME/.cache/atome/ptx_cache`, falling back to a UID-scoped `0700` directory) instead of shared `/tmp/atome_ptx_cache`.
- [ ] **Replace predictable `/tmp/atome_cpu_oracle_suite` fallback (`atome-sfr-bench`, Finding 3):** In `runners/sfr-bench/src/gpu/report.rs` (`ensure_oracle_dir`), replace the fixed shared `/tmp/atome_cpu_oracle_suite` fallback with a user-private `0700` directory (`$XDG_CACHE_HOME/atome/cpu_oracle_suite` / `$HOME/.cache/atome/cpu_oracle_suite` or per-run private directory) so another local user cannot pre-populate a self-consistent `manifest.json`.

### GPU Memory Budgeting & Portability (`v0.3.0`)
- [ ] **Run `>= 75 GiB` `extreme` flagship suites on 24 GiB L4 (`atome-sfr-bench`):** Add a `--vram-cap-gib` budget flag (defaulting to ~85% of detected `nvidia-smi`/CUDA VRAM) to `bepu-hero`, `report-assets-gpu`, `gpu-kernels-bench`, and `pin-cutout-bench` so the full `extreme` precision workload (`220,560` cells × `33G`, `93` replicas, Tier 2b `237,318`-subchannel / `117,493`-pin coupling) runs end-to-end on L4 by trading concurrency for wall-clock time without OOM or precision downgrades.
