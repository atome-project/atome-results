# Provenance Note — `v020_paper_closure/` (Stage 5 Paper-Review Closure)

Archived from Google Drive (`MyDrive/atome/results/nuclear_g4_blackwell_v020/stage5_paper_closure/`) on `2026-12-29` following clean completion of `06_paper_closure.sh` (`=== Stage 5 COMPLETE ===` in `06_paper_closure.log`).

## Hardware & Software Environment
- **Platform:** Google Colab (`Linux x86_64`), `AMD EPYC 9B45` (`48` vCPUs, `176.88 GiB` RAM)
- **GPU:** `NVIDIA RTX PRO 6000 Blackwell Server Edition` (`sm_120`, ECC enabled, driver `580.82.07`, CUDA `13.0`)
- **Nuclear-data bundle:** `JEFF-3.3-ECCO1968-SPX-V15+LOCAL33-PCHIP+CM-superphenix_919+COV` (`v23 + PCHIP`, 24 state-branched regions, `bundle_sha256 = ae46fbfeac1bdb7d680a7a5efeaa11ce8022bd32a5488725c21299cfeca54c9e`)
- **OpenMC CE anchor:** Completed 9-state multi-seed VPS `OpenMC 0.15.3` campaign (`48` seeds, `3.02B` active histories; `k_openmc(CMP) = 1.03798500 ± 2.52 pcm`)

## Sub-Stage Summary

1. **`multiseed_regime_a/` (`5A-1` — Multi-seed BEPU, Regime A Tier 2b subchannel TH)**
   - `5` independent seeds (`0x5EED_0812..0x5EED_0816`) × `93` replicas = `465/465` convergences
   - `k_hot`: pooled `1.024683 ± 856.2 pcm`; `t_fuel_peak_k`: pooled `2,854.95 ± 77.65 K` (`+75.7 K` vs. Tier 1)
   - Solidus crossings (`T > 3,023.35 K`): **`11/465` (`2.37%`, exact Clopper–Pearson 95% CI `[1.19%, 4.19%]`)**, per-seed `[5, 0, 1, 3, 2]`, worst margin `-126.11 K` (`max T_fuel = 3,149.46 K`)

2. **`multiseed_tier1/` (`5A-2` — Multi-seed BEPU, Tier 1 steady matching Paper 1 `@tab:bepu-drivers`)**
   - `5` independent seeds (`0x5EED_0812..0x5EED_0816`) × `93` replicas = `465/465` convergences
   - `k_hot`: pooled `1.024696 ± 856.2 pcm`; `t_fuel_peak_k`: pooled `2,779.27 ± 78.52 K`
   - Solidus crossings: **`3/465` (`0.65%`, exact Clopper–Pearson 95% CI `[0.13%, 1.87%]`)**, per-seed `[1, 0, 0, 1, 1]`, worst margin `-53.21 K`, 1-sided order-2 lower margin positive in `5/5` seeds (`+18.86` to `+111.94 K`)
   - Multi-seed BH-FDR screening confirms `k_fuel`/`h_gap` dominance on `T_fuel_peak` (`5/5` BH & Bonferroni) and drops two borderline single-seed `0x5EED_0812` entrants (`U-235 MT1018` on `k_hot`: `1/5` BH; `O-16 MT2` on `T_Na_out`: `2/5` BH) in favor of `U-238 MT4` (`5/5` BH) and `bundle_friction` (`5/5` BH).

3. **`same_mesh_ablation/` (`5B` — Controlled 2×2 `NEM` vs. `DGFEM-P1 S_N S_4 P_3` on `CMP`)**
   - `8/8` cells complete (`Tri(1)/Tri(2) × 18L/40L`, `same_mesh_ablation_matrix.csv`)
   - `Tri(2) × 40L` `SP3-NEM`: `k = 1.03746392`, `Δk = -52.11 pcm`, `Δρ = -48.39 pcm`, `C_3` power `0.24 / 0.28 / 0.60%`, `70.3 s`
   - `Tri(2) × 40L` `S_N S_4 P_3`: `k = 1.03798321`, **`Δk = -0.18 pcm`**, **`Δρ = -0.17 pcm`**, `C_3` power **`0.38 / 0.43 / 0.78%`**, `1,630.1 s` (**PASS**, `+48.22 pcm` pure same-mesh angular gain over `SP3-NEM`)

4. **`pin_cutout_ablation/` (`5C-1` — 6-point decoupled pin-cutout ablations, Clusters A & B, `40L`)**
   - `peak_vram = 13,266.19 MiB` (`12.96 GiB`), effective algorithmic BW `1,705.63 GB/s`, `357.3 s` combined (`180.2 s` A, `177.1 s` B), adjoint mismatch `3.22e-10` / `3.89e-10 pcm`, atom cons. `2.13e-16` / `2.89e-16`, TH balance `5.87e-15` / `5.77e-15`
   - Cluster A (`ring4_scp_7sa`): `A0 = 2,543.9 K`, `A1 (+hot TH) = 2,527.4 K`, `A2 (+Voronoi geom) = 2,465.0 K (-78.9 K)`, `A3 (+Het XS) = 2,537.0 K (+72.0 K vs A2)`, `A4 (+direct TH) = 2,517.4 K` (`-26.4 K` vs `A0`, `-10.0 K` vs `A1`)
   - Cluster B (`outer_scp_dimep_7sa`): `A0 = 2,871.1 K`, `A1 (+hot TH) = 2,871.3 K`, `A2 (+Voronoi geom) = 2,705.5 K (-165.6 K)`, `A3 (+Het XS) = 2,830.6 K (+125.0 K vs A2)`, `A4 (+direct TH) = 2,826.4 K` (`-44.7 K` vs `A0`, `-44.9 K` vs `A1`)

5. **`pin_cutout_uq/` (`5C-2` — Resumable 93-replica live `JEFF-3.3` full-ablation pin-cutout UQ, Cluster B, `30L`)**
   - `93/93` replicas, `0` NaNs, seed `0x5EED_0812`, `4,540.4 s` replica loop (`48.8 s/rep`; `4,685.5 s` total), `peak_vram = 9,842.19 MiB` (`9.61 GiB`), adjoint `2.22e-11 pcm`
   - Net `ΔT_fuel_cutout = -46.33 ± 1.78 K` (2-sided 95/95 `[-50.00, -41.24 K]`), telescoping into `-156.74 ± 3.49 K` (geom + direct TH) and `+110.41 ± 3.34 K` (Het XS); `Δk_cutout = +6.58 ± 0.33 pcm`
   - Solidus crossings drop `3×` on the identical 93 draws: **`6/93` (Tier 2a) → `2/93` (Tier 3)**; peak clad `+3.84 K`, outlet Na `+2.80 K`
   - Note: `benchmarks/results_gpu/g4/pin_cutouts/` (earlier `C3` `V20-COV` archive) is intentionally left intact for backwards compatibility with `atome-study-superphenix.typ`.
