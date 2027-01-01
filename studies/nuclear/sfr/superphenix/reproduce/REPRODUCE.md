# Reproduction Guide — `superphenix-multiphysics-report` (`ATOME-REPORT-01`)

Reproduces the **Superphénix 919-SA** (`CMP`, `C1D`, `Nominal`) multiphysics validation study (`v0.2.0`).

## Inputs & Data Sources

- **Drive self-contained bundle:** https://drive.google.com/drive/folders/1JKvuJwnAOd1Zdfr8f2GEAUakV3whKthc (`MyDrive/atome/public/superphenix-multiphysics-report/`).
- **GitHub Release (`v0.2.0`):** https://github.com/atome-project/atome-results/releases/tag/v0.2.0 (`spx_v23_1968g_to_33g.tar.gz`, `spx_jeff33_native_v20.tar.gz`, `SHA256SUMS.txt`).

## Quick Start (Local)

Preparation (`install_env.sh`) and execution (`run_cpu.sh` / `run_gpu.sh`) are separated:

```bash
bash reproduce/install_env.sh --cpu --dry-run
bash reproduce/install_env.sh --cpu      # or --gpu on a CUDA host
INPUT_DIR=./inputs OUT_DIR=./results bash reproduce/run_cpu.sh
INPUT_DIR=./inputs OUT_DIR=./results bash reproduce/run_gpu.sh
```

*(Append `--dry-run` to `run_cpu.sh` / `run_gpu.sh` to preview commands. Unified `atome-cli run` execution is scheduled for `v0.3.0`; currently `atome-cli` runs pre-flight inspection.)*

## Quick Start (Google Colab)

Open `run_cpu.ipynb` or `run_gpu.ipynb` from `MyDrive/atome/public/superphenix-multiphysics-report/`.
