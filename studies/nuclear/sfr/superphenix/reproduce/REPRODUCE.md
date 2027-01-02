# Reproduction Guide — `superphenix-multiphysics-report` (`ATOME-REPORT-01`)

Reproduces the **Superphénix 919-SA** (`CMP`, `C1D`, `Nominal`) multiphysics verification and full-core simulation study (`v0.2.0` solvers, annotated tag `report-superphenix-v0.2.0`, 35 pp. PDF).

## Inputs & Data Sources

- **Frozen solver release (`v0.2.0`):** `atome-core@988a7a24`, `atome-nuclear@0f63afd7`, `atome-results@3adc2ce5` (input tarballs on Release `v0.2.0`).
- **Report snapshot tag (`report-superphenix-v0.2.0`):** identifies the exact Typst source, curated `110`-file subset, scoped `SHA256SUMS.txt`, display-derivative checksum manifest, reproduction scripts, and `metadata.yml` (`35 pp.`, verified against target commit SHA and released PDF SHA-256).
- **Drive self-contained bundle:** https://drive.google.com/drive/folders/1JKvuJwnAOd1Zdfr8f2GEAUakV3whKthc (`MyDrive/atome/public/superphenix-multiphysics-report/`).
- **GitHub Release (`v0.2.0`):** https://github.com/atome-project/atome-results/releases/tag/v0.2.0 (`spx_v23_1968g_to_33g.tar.gz`, `spx_jeff33_native_v20.tar.gz`, `SHA256SUMS.txt`).
- **Git curated report subset:** `studies/nuclear/sfr/superphenix/results/v0.2.0/{cpu,gpu}/` tracks **only** the `110` curated summary CSVs and final SVGs read by `atome-study-superphenix.typ` plus `PROVENANCE.txt`, `SUMMARY.txt`, and scoped `SHA256SUMS.txt` (`37` CPU + `77` GPU entries, `4.18 MB`, hashes matching Drive verbatim). Complete raw outputs (`146` CPU + `164` GPU files incl. oracles, replica dumps, `.atgtt`, and logs) remain strictly on Drive.

## Verified `v0.2.0` Runs

| Mode | Timestamp (UTC) | Hardware | Precision | Result | Checksummed Files |
| :--- | :--- | :--- | :--- | :--- | :--- |
| CPU | `2027-01-01T18:06:42Z` | Linux `x86_64` (Colab High-RAM) | `standard` | `10/10 PASS` (`failed_count=0`) | `146` (`results/cpu/SHA256SUMS.txt`) |
| GPU | `2027-01-02T05:22:54Z` | `NVIDIA RTX PRO 6000 Blackwell Server Edition` (`sm_120`, `97,887 MiB`) | `extreme` | `16/16 PASS` (`failed_count=0`, `33m 14s`) | `164` (`results/gpu/SHA256SUMS.txt`) |

## Quick Start (Local)

Preparation (`install_env.sh`) and execution (`run_cpu.sh` / `run_gpu.sh`) are separated:

```bash
bash reproduce/install_env.sh --cpu --dry-run
bash reproduce/install_env.sh --cpu      # or --gpu on a CUDA host
INPUT_DIR=./inputs OUT_DIR=./results bash reproduce/run_cpu.sh
INPUT_DIR=./inputs OUT_DIR=./results bash reproduce/run_gpu.sh
```

*(Append `--dry-run` to `run_cpu.sh` / `run_gpu.sh` to preview commands. Unified `atome-cli run` execution is scheduled for `v0.3.0`; currently `atome-cli` runs pre-flight inspection.)*

## Rebuild Monograph PDF Offline

`atome-study-superphenix.typ` reads strictly from `studies/nuclear/sfr/superphenix/results/v0.2.0/{gpu,cpu}/`:

```bash
make docs-superphenix   # -> export/atome-study-superphenix.pdf (35 pp., 0 warnings)
```

## Quick Start (Google Colab)

Open `run_cpu.ipynb` or `run_gpu.ipynb` from `MyDrive/atome/public/superphenix-multiphysics-report/`.
