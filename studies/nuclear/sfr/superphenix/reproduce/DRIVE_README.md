# `superphenix-multiphysics-report` (`ATOME-REPORT-01`) — Self-Contained Reproduction Bundle

- **Report:** *ATOME-REPORT-01: Superphénix 919-SA Multiphysics Study*
- **Software release:** `v0.2.0`
- **Git source:** https://github.com/atome-project/atome-results/tree/main/studies/nuclear/sfr/superphenix
- **Release assets:** https://github.com/atome-project/atome-results/releases/tag/v0.2.0

## Contents

- `install_env.sh` — clones `v0.2.0` repos and builds required CPU/GPU binaries (`--cpu`, `--gpu`, `--dry-run`).
- `run_cpu.sh` / `run_cpu.ipynb` — runs `superphenix-model` and CPU oracle checks.
- `run_gpu.sh` / `run_gpu.ipynb` — runs CUDA parity oracle, `bepu-hero`, and `atome-sfr-bench` on GPU.
- `inputs/` — `JEFF-3.3` HDF5 bundle archives (`SHA256SUMS.txt`) + `superphenix_919*.json` core maps.
- `results/` — latest verified `v0.2.0` run outputs (`PROVENANCE.txt` + `SHA256SUMS.txt`).

## Local Usage

```bash
bash install_env.sh --cpu          # or --gpu (add --dry-run to preview)
INPUT_DIR=./inputs OUT_DIR=./results bash run_cpu.sh
INPUT_DIR=./inputs OUT_DIR=./results bash run_gpu.sh
```
