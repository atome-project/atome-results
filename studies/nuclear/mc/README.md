# Continuous-Energy Monte Carlo Verification Study (`atome-continuous-mc`)

This study verifies `atome-continuous-mc` (built on the physics-agnostic verified `atome-mc` substrate) across all three pre-registered Paper 3 validation tiers and tracks the transition from the completed 6-core VPS `OpenMC 0.15.3` 9-state Superphénix campaign (`3.02B` active histories) to live NVIDIA GPU certification.

## Structure

- `model/` (`mc-model` crate): deterministic CPU verification runner emitting four SHA-256-sealed oracle CSVs under `results/mc_verify/`.
- `report/atome-study-mc.typ`: Typst technical report compiled to `export/atome-study-mc.pdf`.
- `results/mc_verify/`: `oracle_mc_cpu_parity.csv`, `oracle_mc_tier1_icsbep.csv`, `oracle_mc_tier2_spx.csv`, `oracle_mc_tier3_fusion.csv`, `manifest.txt`, and `SHA256SUMS`.

## Reproducibility

```zsh
cargo run -p mc-model --locked
cargo run -p mc-model --locked -- --emit-oracles studies/nuclear/mc/results/mc_verify
typst compile --root . studies/nuclear/mc/report/atome-study-mc.typ export/atome-study-mc.pdf
```

For full live-GPU certification (6/6 `nvcc` 0-spill, live parity, 4-tool `compute-sanitizer`, Tier 1–3, scaling & energy-sort ablation):

```bash
bash atome-nuclear/scripts/mc_gpu_cert.sh --out-dir export/mc_gpu_cert
```
