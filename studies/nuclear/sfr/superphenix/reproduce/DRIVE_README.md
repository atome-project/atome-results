# `superphenix-multiphysics-report` (`ATOME-REPORT-01`) — Self-Contained Reproduction Bundle

- **Report:** *ATOME-REPORT-01: Multiphysics Verification and Full-Core Simulation of Sodium-Cooled Fast Reactors* (`v0.2.0`, 33 pp.)
- **Frozen solver release:** `v0.2.0` (`atome-core@988a7a24`, `atome-nuclear@0f63afd7`, `atome-results@3adc2ce5`)
- **Immutable report snapshot:** https://github.com/atome-project/atome-results/tree/report-superphenix-v0.2.0/studies/nuclear/sfr/superphenix (`report-superphenix-v0.2.0`)
- **Release assets:** https://github.com/atome-project/atome-results/releases/tag/v0.2.0 · https://github.com/atome-project/atome-results/releases/tag/report-superphenix-v0.2.0

## Contents

- `atome-study-superphenix.pdf` — compiled `ATOME-REPORT-01 (v0.2.0 / snapshot report-superphenix-v0.2.0)` monograph (33 pp., derived strictly from `results/{cpu,gpu}/`; SHA-256: `dc51bbe016443881896989f48039d97b8fbeda005764e66818fd6e9dc05935db`).
- `install_env.sh` — clones frozen `v0.2.0` repos (`atome-core`, `atome-mc`, `atome-nuclear`, `atome-astro`, `atome-results`) and builds `atome-cli` + `atome-sfr-bench` (`--cpu`, `--gpu`, `--dry-run`).
- `run_cpu.sh` / `run_cpu.ipynb` — runs the full 10-stage CPU `Standard` reproduction suite (`preflight`, `dump_oracle`, `report_assets`, `subchannel_bench`, `spx_ce_bench`, `spx_het_sph`, `bepu_transient`, `deplete_3d`, `transient_3d`, `atg_bench`).
- `run_gpu.sh` / `run_gpu.ipynb` — runs the full 16-stage CUDA `Extreme` reproduction suite (`preflight`, `cuda_tests`, `oracle_parity`, phased `report_assets_gpu` `m0-m6`/`m7-m8a`/`m8b`/`m8c`, `bepu_hero` Regimes A & B, `pin_cutouts`, `spx_ce_bench`, `deplete_3d`, `transient_3d`, `atg_bench`).
- `inputs/` — `JEFF-3.3` HDF5 archives (`spx_v23_1968g_to_33g.tar.gz`, `spx_jeff33_native_v20.tar.gz`, `SHA256SUMS.txt`) + `superphenix_919*.json` core maps.
- `results/` — verified `v0.2.0` run archives (`PROVENANCE.txt`, `SUMMARY.txt`, `SHA256SUMS.txt`):
  - `results/cpu/` — `2027-01-01T18:06:42Z`, `Standard` precision, **`10/10 PASS`** (`failed_count=0`), `146` SHA-256-verified files.
  - `results/gpu/` — `2027-01-02T05:22:54Z`, `NVIDIA RTX PRO 6000 Blackwell Server Edition` (`sm_120`, `97,887 MiB`), `Extreme` precision, **`16/16 PASS`** (`failed_count=0`, `33m 14s`), `164` SHA-256-verified files.

## Local Usage

```bash
bash install_env.sh --cpu          # or --gpu (add --dry-run to preview)
INPUT_DIR=./inputs OUT_DIR=./results bash run_cpu.sh
INPUT_DIR=./inputs OUT_DIR=./results bash run_gpu.sh
```

## Verify Checksums

```bash
(cd inputs && sha256sum -c SHA256SUMS.txt)
(cd results/cpu && sha256sum -c SHA256SUMS.txt)
(cd results/gpu && sha256sum -c SHA256SUMS.txt)
```
