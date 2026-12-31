# Atome Ecosystem — Unified CPU ↔ GPU Optimization Report (v0.2.0)

- **CPU Baseline:** Apple M2 (ARM64, 8 cores) — `xcrun xctrace` hardware PMU (`14/14` workloads across all 5 layers) + Criterion/OxCaml/Rust microbenchmarks (`83` master rows)
  - Data: [cpu_microbench_master.csv](file:///Users/ugo/Info_projet_perso/atome-project/atome-results/benchmarks/results_cpu/apple_m2/cpu_microbench_master.csv), [cpu_pmu_counters.csv](file:///Users/ugo/Info_projet_perso/atome-project/atome-results/benchmarks/results_cpu/apple_m2/pmu/cpu_pmu_counters.csv)
- **GPU Baseline:** NVIDIA L4 (`sm_89`, `23,034 MiB` VRAM, driver `580.82.07`, `2040 MHz / 6251 MHz`, `72.00 W`) — `62` master timing rows, hardened `ptxas` audit (`196` functions across `22` `.cu` files), Nsight Systems (`nsys`) timeline, and targeted 3-layer Nsight Compute (`ncu`) capture (`32` kernels across Nuclear, Continuous-MC, and Astro)
  - Data: [gpu_microbench_master.csv](file:///Users/ugo/Info_projet_perso/atome-project/atome-results/benchmarks/results_gpu/l4/microbench_v020/gpu_microbench_master.csv), [ptxas_all_kernels.csv](file:///Users/ugo/Info_projet_perso/atome-project/atome-results/benchmarks/results_gpu/l4/microbench_v020/ptxas_all_kernels.csv), [ncu_all_layers_summary.csv](file:///Users/ugo/Info_projet_perso/atome-project/atome-results/benchmarks/results_gpu/l4/microbench_v020/ncu/ncu_all_layers_summary.csv), [precond_ablation.csv](file:///Users/ugo/Info_projet_perso/atome-project/atome-results/benchmarks/results_gpu/l4/microbench_v020/nuclear/precond/precond_ablation.csv), [atg_int8_bench.csv](file:///Users/ugo/Info_projet_perso/atome-project/atome-results/benchmarks/results_gpu/l4/microbench_v020/nuclear/atg_int8_bench.csv), [mc_gpu_tiers.csv](file:///Users/ugo/Info_projet_perso/atome-project/atome-results/benchmarks/results_gpu/l4/microbench_v020/mc/mc_gpu_tiers.csv), [stage2_nuclear_nsys.log](file:///Users/ugo/Info_projet_perso/atome-project/atome-results/benchmarks/results_gpu/l4/microbench_v020/logs/stage2_nuclear_nsys.log)
- **Scorecard Status:** `PASS=25 FAIL=0 G4-RERUN=0 EXTERNAL=1 DEFERRED=1` (zero merges to `main`; all fixes target dev branches).

---

## 1. Executive Summary & Ranked Fix Backlog

Hardware counters on both Apple M2 and NVIDIA L4 isolate **three P0 bottlenecks** that dominate wall time across the entire ecosystem, followed by **three P1 structural clusters** and **two P2 polish items**:

| Priority | Repo | Target File / Symbol | Counter-Proven Root Cause | Concrete Fix | Expected Speedup | Verification Gate |
| :---: | :--- | :--- | :--- | :--- | :---: | :--- |
| **P0-1** | `atome-astro` | [stars_rt.cu#L1039-L1205](file:///Users/ugo/Info_projet_perso/atome-project/atome-astro/crates/atome-astro-stars/kernels/stars_rt.cu#L1039-L1205) (`stars_tde_trace`) | `17,696 ms` @ 1080p (**130× slower** than `star_solar`): `SM=84.95%`, `DRAM=0.00%`, `L1 Miss=0.02%`, `Occ=16.08%`, `156` regs. Recomputes 72 static knot coords via 4× FP64 `sin/cos` inside 280-step loop per pixel. | Precompute 72 knots `(xk, yk, zk, inv_ws2, ht)` once per block in `__shared__` (~2.8 KB) or constant buffer + AABB early-reject + cap regs `<=96`. | **20×–60×** (`17.7 s → 0.3–0.8 s`) | `stars_verify` oracle parity + 4-tool sanitize + `stars_gpu_microbench.csv` |
| **P0-2** | `atome-nuclear` | [subchannel_th.cu#L313](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-cuda/kernels/subchannel_th.cu#L313) (`subchannel_axial_march_block_f64`, `subchannel_pin_tdma_f64`) | **78.0% of NSYS GPU kernel time** (`47.2%` TDMA + `30.8%` axial march, `<0.5 GB/s`). Axial: **`95,612` live spill req**, `57,762` div br, `17.06/32` active, `58%` excessive sectors. TDMA: `2,304 B` stack, `128` regs, `27.18%` occ, `58.91%` L1 miss. | Stream Thomas TDMA with minimal `c_prime`/`d_prime` in `__shared__` (`128 → <=64` regs, `0 B` stack); hoist `pow(b_pct, 3.265)`; replace inner `pow` with verified `exp(c*log(x))`; coalesce pin-power/CSR loads; fix `__launch_bounds__` (`0` spills). | **4×–10×** (`846 ms → 85–200 ms`) | `subchannel` GPU vs CPU parity (`0` regression) + `ptxas` 0-spill + NCU spill=0 |
| **P0-3** | `atome-nuclear` + `atome-mc` | [collision.cu#L648-L740](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-continuous-mc/kernels/collision.cu#L648-L740) (`collision_ce`), [advance_track.cu#L560](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-continuous-mc/kernels/advance_track.cu#L560) (`advance_track_and_tally`), CPU `ParticleBank` | GPU `collision_ce`: `398.8 µs`, **`10.53/32` active threads/warp** (early-return on `lane_route`), `34%` excessive sectors, `60.5%` L1 / `59.0%` L2 miss. `order=energy` sort cuts `spx-cmp-het` 1M rate **2.06×** (`2.32M → 1.13M p/s`). CPU: `34.6%` discarded / `1.99` Br MPKI, `4t` L1D MPKI triples (`2.11 → 6.70`), `mc_cuda_bench_host` `37.3` L1D / `28.3` dTLB MPKI. | Compact collision queue in `build_round_flags` (`10.5 → ~30/32` active); default `order=stable` when XS fits L2 (periodic energy sort on full ENDF); 128 B cache-line-padded CPU per-thread tallies; AoSoA host `ParticleBank`. | **2×–3×** GPU & CPU | `parity-gpu` (0-ULP / statistical) + `compute-sanitizer` 4-tool + `bench-scaling` |
| **P1-1** | `atome-astro` | [grrt_kerr.cu#L1734](file:///Users/ugo/Info_projet_perso/atome-project/atome-astro/crates/atome-astro-rt/kernels/grrt_kerr.cu#L1734) (`grrt_kerr_step`) | `SM=1.33%`, `Occ=6.43%`, `186` regs, `208 B` stack (5 `_noinline` helpers), **`10.07/32` active threads** (no ray compaction). `kerr_grrt_1080p` = `30.95 s`. | Compact active rays every `16–32` steps; inline hot RK4 step with `__launch_bounds__(128, 2)` (`<=128` regs); FP32 shading. | **3×–5×** (`30.9 s → 6–10 s`) | `kerr-parity` + Bardeen shadow oracle + `bench_blackhole.csv` |
| **P1-2** | `atome-nuclear` | [sp3_bsr_kernels.cu#L2108](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-cuda/kernels/sp3_bsr_kernels.cu#L2108), [cram16_batched.cu#L185](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-cuda/kernels/cram16_batched.cu#L185), [cmfd_resident.cu#L1102](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-cuda/kernels/cmfd_resident.cu#L1102), [atg_int8_kernels.cu#L253](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-cuda/kernels/atg_int8_kernels.cu#L253) | `spx33g_sp3` = **`2.72 s` vs `<=1.00 s` gate** (NSYS: `810.7 ms` H2D + `378.2 ms` D2H across `2,648` calls). `sp3_compact_spmv_f64`: **68% excessive sectors**, **60.8% branch eff**, CPU **29.1 L1D load MPKI**. `cram16`: **`8.30%` occ** (`0.0` waves), `56/288 B` spill. `coarse_bicgstab_1block_f64`: `72/144 B` spill. `atg_tiled_s8`: `72.1%` L1 miss, `49%` excessive sectors (`4.21 ms` vs `batched_s8` `1.32 ms`). | Default `f32` precond (`1.66×` `pcg_1g`, `-96 MiB`, `0.000000 pcm` diff); device-resident convergence flags & CMFD buffers (cut `1.19 s` PCIe); Morton/RCM ordering + interior/boundary row split; 16-thr/warp-per-zone CRAM; eliminate final CMFD spill (`22/22` 0-spill); dispatch `dp4a` for `N<=33` (`1.95×` @ `s4`) + `+1` SMEM pad. | **2.5×–3×** (`spx33g` `<1.0 s`), **3×–6×** CRAM | `spx33g_sp3 <= 1.00 s`, `0.000000 pcm` delta, `ptxas` 22/22 0-spill |
| **P1-3** | `atome-astro` | [galaxy_lbvh_build.cu#L232](file:///Users/ugo/Info_projet_perso/atome-project/atome-astro/crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu#L232), [galaxy_tree.cu#L381](file:///Users/ugo/Info_projet_perso/atome-project/atome-astro/crates/atome-astro-galaxy/kernels/galaxy_tree.cu#L381) | CPU #1 branch mispredict (**4.771 Br MPKI, 25.7% discarded**) + **18.72 L1D load MPKI**. GPU: `karras_ranges` (`82.9%` br eff, `37%` excessive sectors) + **15 separate `merge_depth` launches** (`54.9%` L1 / `64.0%` L2 miss, `57%` excessive sectors, `Occ=13.5%`, `10.7/32` active); `lbvh_quad_f32` regresses (`56.9` vs `46.0 ms` @ 65k). | Single bottom-up atomic-counter AABB pass (`15 → 1` launch); 64 B aligned node layout; branchless Karras prefix search; re-benchmark quad vs monopole with filtered `ncu` capture for `tree_accel`/`sph`/`volrt`. | **2×–4×** LBVH build + CPU tree | `lbvh-sph-parity` + gravity CDF oracle + filtered NCU |
| **P2-1** | `atome-astro` | [stars_rt.cu#L1255](file:///Users/ugo/Info_projet_perso/atome-project/atome-astro/crates/atome-astro-stars/kernels/stars_rt.cu#L1255) (`photosphere`, `pulsar`, `supernova`) | `SM=81–84%`, `DRAM=0.00%`, `136–146` regs, `Occ=11–15%`: FP64 compute-bound on 1:64 Ada L4 (`507–1,113 ms` @ 1080p). | FP32 procedural noise/shading (`s_fbm_vnoise3`) + lower register pressure. | **3×–10×** @ 1080p | `stars-verify` parity + visual delta check |
| **P2-2** | `atome-ndgen` + `atome-core` | `broadr_point_sigma1_64`, `groupr_collapse_ecco33_pu241`, `tdma_solve` | `ndgen` already peaks at **5.79 IPC** (`69.3%` useful), but allocates `3.16M–3.51M` minor words in `broadr`/`groupr`. `tdma_solve` is `60.4%` processing-bound (`0.158` L1D MPKI). | Reuse OxCaml `Local_` workspace buffers in `broadr`/`groupr`; 4/8-wide SIMD batched `tdma_solve` on CPU. | **1.3×–2×** | `make test` (`131/131`) + Criterion/OxCaml bench |

---

## 2. Cross-Platform Benchmark Overview (Apple M2 CPU vs NVIDIA L4 GPU)

### 2a. `atome-nuclear` GPU Highlights & Ablations
- **`spmv_bsr` (`220,560` cells):** `0.050 ms` (`749.04 GB/s` effective via L2/texture residency, `249.7%` of `300 GB/s` DRAM nominal peak).
- **`spmv_dot` (`220,560` cells):** `0.057 ms` (`716.32 GB/s`).
- **`pcg_1g` (`220,560` cells):** `6.282 ms` (`570.92 GB/s`).
- **`scatter_33g` (`220,560×33G`):** `0.776 ms` (`300.07 GB/s`).
- **`spx33g_sp3` (`220,560×33G` full solve):** **`2,721.023 ms`** (**FAIL** vs `<= 1,000 ms` gate; `2,244 MiB` VRAM).
- **`pin_recon` (`117,493` pins):** `0.012 ms` (`153.88 GB/s`).
- **`cram16` (`2,048z×16n`):** `2.569 ms` (`3.78 GB/s`, `228 MiB` VRAM).
- **`th_mox_fluid` / `th_mox_tdma`:** `343.980 ms` (`0.45 GB/s`) / **`501.627 ms`** (`0.43 GB/s`) — dominates full-core wall time.
- **`th_rb_fluid` / `th_rb_tdma`:** `42.150 ms` / `76.923 ms`.
- **`pcie_h2d` / `pcie_d2h` (`111.1 MiB`):** `25.098 ms` / `25.096 ms` (`4.64 GB/s`).

**Preconditioner Ablation (`precond_ablation.csv`):**
| Precond | `pcg_1g` Iters | `pcg_1g` Median (ms) | `pcg_1g` BW (GB/s) | Full 33G Total (s) | Fine PCG (s) | Peak VRAM (MiB) | `keff` | `Δk` vs `f64` (pcm) |
| :---: | :---: | ---: | ---: | ---: | ---: | ---: | :---: | :---: |
| **`f32`** | 49 | **6.087** (**1.66×**) | **589.27** | **2.749** | **1.016** | **2,244** (**-96 MiB**) | `0.9751504937` | **`0.000000`** |
| `f64` | 49 | 10.117 | 371.61 | 2.929 | 1.235 | 2,340 | `0.9751504937` | `0.000000` |

**Ozaki INT8 (`atg_int8_bench.csv`, all `wraparound_free=true`):**
| Case | Batch × M×N×K | Mode | Slices | Median (ms) | Eff GFLOP/s | Speedup vs FP64 | Rel L2 Err |
| :--- | :---: | :--- | :---: | ---: | ---: | :---: | :---: |
| `scatter_33g` | `2048 × 33³` | `fp64_native` | 0 | 0.775 | 189.9 | `1.00×` | `0.000e0` |
| `scatter_33g` | `2048 × 33³` | **`atg_s4_dp4a`** | 4 | **0.398** | **369.5** | **`1.95×`** | `3.121e-9` |
| `scatter_33g` | `2048 × 33³` | `atg_s6_dp4a` / `s8_dp4a` | 6 / 8 | 0.865 / 1.506 | 170.1 / 97.8 | `0.90× / 0.52×` | `1.30e-13 / 2.47e-16` |
| `scatter_33g` | `2048 × 33³` | `atg_s8_tc` | 8 | 3.432 | 42.9 | `0.23×` | `2.467e-16` |
| `cram_64x64` | `256 × 64³` | `fp64_native` | 0 | 0.717 | 187.2 | `1.00×` | `0.000e0` |
| `cram_64x64` | `256 × 64³` | **`atg_s4_tc` / `s6_tc` / `s8_tc`** | 4 / 6 / 8 | **0.225 / 0.336 / 0.524** | **596.0 / 399.6 / 256.0** | **`3.18× / 2.13× / 1.37×`** | `3.12e-9 / 1.30e-13 / 3.10e-16` |
| `dense_128x128` | `64 × 128³` | `fp64_native` | 0 | 1.393 | 192.7 | `1.00×` | `0.000e0` |
| `dense_128x128` | `64 × 128³` | **`atg_s4_tc` / `s6_tc` / `s8_tc`** | 4 / 6 / 8 | **0.336 / 0.588 / 0.918** | **799.2 / 456.7 / 292.4** | **`4.15× / 2.37× / 1.52×`** | `3.12e-9 / 1.30e-13 / 4.09e-16` |

### 2b. `atome-continuous-mc` CPU (Apple M2) vs GPU (NVIDIA L4)
- **Cross-tier L4 (`100k × 8` batches, toy CE):**
  - `icbep-godiva`: **`15.01M p/s`** (`0.040 s`, `217` rounds) — **`7.2×` M2 1T** (`2.07M p/s`) and **`3.0×` M2 8T** (`5.00M p/s`).
  - `fusion-dt-lipb`: **`6.04M p/s`** (`0.099 s`, `533` rounds).
  - `spx-cmp-het`: `0.53M p/s` (`1.137 s`, `8,155` rounds, `energy` sort).
- **Sort Ablation (`spx-cmp-het`, toy CE, L4):**
  - `n=10k`: `stable` `137.9k p/s` vs `energy` `89.5k p/s` (`1.54×`).
  - `n=100k`: `stable` `994.6k p/s` vs `energy` `527.8k p/s` (`1.88×`).
  - `n=1M`: `stable` **`2.320M p/s`** (`2.586 s`) vs `energy` `1.127M p/s` (`5.324 s`) — **`stable` is `2.06×` faster** when XS fits L2.
- **CPU scaling (`icbep-godiva`, 100k/batch):** `1T=2.07M` (`100%`), `2T=3.12M` (`1.51×`, `75.2%`), `4T=4.59M` (`2.22×`, `55.4%`), `8T=5.00M p/s` (`2.41×`, `30.1%`).

### 2c. `atome-astro` CPU (Apple M2) vs GPU (NVIDIA L4)
| Workload | Dims / N | M2 CPU (ms) | L4 GPU (ms) | L4 Throughput | Speedup vs M2 |
| :--- | :---: | ---: | ---: | ---: | :---: |
| `schwarzschild_grrt` | `256×144` | 198.52 | 55.15 | 2.674 mrays/s | **3.6×** |
| `kerr_grrt` | `256×144` | 712.01 | 180.85 | 0.815 mrays/s | **3.9×** |
| `kerr_grrt_1080p` | `1920×1080` | — | **30,947.97** | 1.072 mrays/s | — |
| `kerr_slowlight_flare` | `256×144` | 833.99 | 198.82 | 0.742 mrays/s | **4.2×** |
| `kerr_grmhd_mad` | `256×144` | 511.68 | 130.26 | 0.566 mrays/s | **3.9×** |
| `kerr_pol_230ghz` | `128×128` | 203.05 | 55.98 | 0.293 mrays/s | **3.6×** |
| `postproc_bloom_ppm` | `1280×720` | 79.01 | 12.81 | 71.937 mpx/s | **6.2×** |
| `direct_nbody` | `N=2048` | 16.31 | 6.08 | 164.483 steps/s | **2.7×** |
| `lbvh_gravity` | `N=4096` / `65536` | 6.83 / — | 5.65 / 45.97 | 176.86 / 21.75 steps/s | **1.2×** @ 4k |
| `lbvh_quad_f32_gravity` | `N=4096` / `65536` | 6.33 / — | 7.71 / **56.87** | 129.78 / 17.58 steps/s | **0.8×** @ 4k (regresses) |
| `sph_coupled` | `N=16384` / `65536` | — | 62.36 / 144.91 | 16.04 / 6.90 steps/s | — |
| `volrt_standard_1080p` | `N=16384` | — | 1,518.75 | 1.365 mrays/s | — |
| **`tde_stream` (Stars)** | `1920×1080` | *(43.89 @ 256p)* | **17,696.06** | **0.117 mrays/s** | *(Est. 18K: 1,934 s)* |
| `snia_w7` / `wolf_rayet` / `type_ii` | `1920×1080` | — | 1,113.05 / 790.01 / 742.90 | 1.86 / 2.62 / 2.79 mrays/s | — |
| `kilonova` / `pulsar_sly4` / `star_solar` | `1920×1080` | — | 687.04 / 506.68 / 136.16 | 3.02 / 4.09 / 15.23 mrays/s | — |

---

## 3. Complete Hardware Counter Evidence Matrix

### 3a. Apple M2 Hardware PMU (`14` Workloads, `xcrun xctrace`)
| Layer | Workload | IPC | L1D Load MPKI | L1D Total MPKI | dTLB MPKI | Branch MPKI | Useful % | Processing % | Delivery % | Discarded % |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `core` | `csr_transpose` | 4.68 | 1.545 | 2.768 | 0.005 | 0.833 | 64.5 | 26.2 | 2.3 | 7.0 |
| `core` | `pav_increasing_f64` | 3.94 | 0.050 | 1.563 | 0.006 | 1.217 | 48.8 | 29.9 | 6.6 | 14.6 |
| `core` | `tdma_solve` | 2.57 | 0.049 | 0.158 | 0.004 | 1.310 | 33.0 | **60.4** | 1.3 | 5.4 |
| `mc` | `mc_cuda_bench_host` | 3.03 | 13.644 | **37.300** | **28.272** | 0.186 | 38.5 | 52.3 | 2.7 | 6.5 |
| `nuclear` | `spmv_fine` | 2.55 | **29.105** | **35.760** | 0.421 | 0.206 | 42.2 | 31.9 | 14.1 | 11.8 |
| `nuclear` | `ic0_fine` | 2.87 | 12.591 | 15.152 | 0.219 | 0.169 | 43.7 | 28.0 | 15.7 | 12.5 |
| `nuclear` | `pcg_fine` | 2.73 | 7.168 | 12.904 | 0.215 | 0.314 | 42.2 | 32.4 | 12.7 | 12.7 |
| `nuclear` | `tdma_fine` | 4.35 | 0.015 | 0.019 | 0.002 | 0.117 | 54.5 | 41.9 | 2.7 | 0.8 |
| `nuclear` | `continuous_mc_godiva_1t` | 3.03 | 1.489 | 2.113 | 0.251 | **1.992** | 40.3 | 22.0 | 3.1 | **34.6** |
| `nuclear` | `continuous_mc_godiva_4t` | 2.99 | 2.302 | **6.695** | 0.329 | **1.979** | 40.6 | 23.8 | 2.9 | **32.6** |
| `ndgen` | `ndgen_kernels_pu241` | **5.79** | 1.282 | 2.199 | 0.009 | 0.322 | **69.3** | 19.0 | 6.7 | 4.9 |
| `astro` | `astro_kerr_grrt` | 1.80 | 0.054 | 0.068 | 0.004 | 0.401 | 29.6 | **67.8** | 0.9 | 1.6 |
| `astro` | `astro_galaxy_lbvh` | 1.98 | **18.715** | 18.955 | 0.014 | **4.771** | 30.9 | 36.0 | 7.5 | **25.7** |
| `astro` | `astro_stars_bench` | 3.05 | 0.094 | 0.124 | 0.004 | 0.583 | 44.1 | 50.3 | 2.2 | 3.4 |

### 3b. NVIDIA L4 3-Layer NCU Hardware Counters (`32` Kernels)
| Layer | Target | Kernel | n | Dur (µs) | SM % | DRAM % | L1 Miss % | L2 Miss % | Br Eff %¹ | Div Br | Active / Warp | Not-Pred | Occ % (Th %) | Regs | Spills | Exc Sect % |
| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :---: | ---: | ---: | ---: |
| `astro` | `bh` | `grrt_kerr_step` | 12 | 10,419.3 | 1.33 | 0.01 | 1.61 | 4.70 | 97.14 | 4.46 | **10.07** | 9.80 | **6.43** (16.7) | 186 | 0 | 7% |
| `astro` | `galaxy` | `galaxy_lbvh_karras_ranges`² | 1 | 24.2 | 9.27 | 2.06 | 8.18 | 33.98 | **82.94** | 38.87 | 12.98 | 11.53 | 12.01 (100) | 18 | 0 | **37%** |
| `astro` | `galaxy` | `galaxy_lbvh_merge_depth`² | 15 | 15.1 | 7.93 | 9.71 | **54.93** | **63.99** | 100.00 | 0.00 | **10.73** | 10.13 | **13.47** (100) | 36 | 0 | **57%** |
| `astro` | `stars` | `stars_photosphere_trace` | 2 | 94,966.4 | 81.23 | 0.00 | 7.79 | 3.23 | 97.55 | 984.60 | 27.45 | 27.19 | **11.04** (16.7) | 146 | 0 | 0% |
| `astro` | `stars` | `stars_pulsar_trace` | 1 | 99,280.5 | 83.95 | 0.00 | 12.60 | 3.19 | 97.72 | 1,917.98 | 28.83 | 28.15 | **14.66** (16.7) | 146 | 0 | 0% |
| `astro` | `stars` | `stars_supernova_trace` | 3 | 157,635.5 | 82.15 | 0.00 | 7.97 | 6.00 | 96.18 | 3,820.99 | 27.07 | 26.84 | **13.73** (16.7) | 136 | 0 | — |
| `astro` | `stars` | `stars_tde_trace` | 1 | **3,346,213.5** | **84.95** | **0.00** | 0.02 | 1.62 | 99.96 | 1,466.89 | 30.99 | 29.03 | **16.08** (16.7) | 156 | 0 | 0% |
| `mc` | `spx100k` | `advance_track_and_tally` | 1 | 222.0 | 76.07 | 23.07 | **75.29** | **61.84** | 91.33 | 24.52 | 31.40 | 28.70 | 55.42 (66.7) | 62 | 0 | — |
| `mc` | `spx100k` | `build_round_flags` | 1 | 7.7 | 8.99 | 38.71 | 92.58 | 84.98 | 0.00¹ | 0.00 | 32.00 | 27.43 | 76.90 (100) | 16 | 0 | — |
| `mc` | `spx100k` | `collision_ce` | 1 | **398.8** | 72.88 | 9.81 | **60.53** | **59.01** | 93.00 | 38.24 | **10.53** | 9.95 | 52.05 (66.7) | 56 | 0 | **34%** |
| `mc` | `spx100k` | `compact_queue` | 4 | 8.5 | 16.41 | 39.38 | 94.61 | 41.71 | 100.00 | 0.00 | 32.00 | 25.41 | 72.74 (100) | 20 | 0 | 2% |
| `mc` | `spx100k` | `compact_queue_block_scan` | 4 | 7.2 | 21.62 | 5.48 | 99.44 | 11.09 | 98.57 | 1.69 | 31.52 | 26.85 | 69.90 (100) | 27 | 0 | — |
| `mc` | `spx100k` | `compact_queue_scan_blocks` | 3 | 10.6 | 0.45 | 0.29 | 100.00 | 24.07 | 98.75 | 0.00 | 31.89 | 18.51 | 16.24 (100) | 40 | 0 | — |
| `mc` | `spx100k` | `energy_bit_flag` | 3 | 5.7 | 7.41 | 25.64 | 87.46 | 74.28 | 0.00¹ | 0.00 | 32.00 | 30.32 | 74.52 (100) | 16 | 0 | — |
| `mc` | `spx100k` | `energy_bit_scatter` | 3 | 9.8 | 9.93 | 50.06 | 100.00 | 60.74 | 0.00¹ | 0.00 | 32.00 | 29.94 | 77.68 (100) | 16 | 0 | — |
| `mc` | `spx100k` | `energy_bucket_keys` | 1 | 57.5 | 66.47 | 7.52 | 96.24 | 71.46 | 100.00 | 0.00 | 31.99 | 26.00 | 69.06 (100) | 22 | 0 | 9% |
| `mc` | `spx100k` | `geom_distance_csg` | 1 | 57.7 | 56.26 | 44.60 | 95.46 | 71.10 | 100.00 | 0.00 | 32.00 | 30.40 | 57.15 (66.7) | 54 | 0 | — |
| `mc` | `spx100k` | `surface_cross_csg` | 1 | 7.9 | 5.24 | 37.80 | 100.00 | 90.17 | 0.00¹ | 0.00 | 32.00 | 28.00 | 67.75 (83.3) | 48 | 0 | — |
| `mc` | `spx100k` | `xs_lookup` | 1 | 69.9 | 74.49 | 8.41 | 84.61 | 26.19 | 100.00 | 0.00 | 32.00 | 28.85 | 71.03 (100) | 31 | 0 | — |
| `nuclear` | `cram` | `cram16_batched_ipf_f64` | 1 | 6,391.7 | 17.54 | 0.09 | 51.32 | 0.34 | 99.95 | 1.79 | 31.96 | 30.97 | **8.30** (50.0) | 80 | 0 | 8% |
| `nuclear` | `pcg` | `sp3_pcg_init_scalars_tol_f64` | 1 | 10.4 | 0.49 | 1.29 | 94.48 | 44.74 | 97.73 | 0.01 | 28.91 | 27.74 | 12.45 (100) | 40 | 0 | 3% |
| `nuclear` | `pcg` | `sp3_pcg_update_p_dev_f64` | 4 | 31.8 | 30.52 | 81.49 | 62.58 | 66.40 | 0.00¹ | 0.00 | 32.00 | 30.06 | 82.35 (100) | 16 | 0 | — |
| `nuclear` | `pcg` | `sp3_pcg_xr_precond_dots_beta_f32_f64` | 5 | 101.4 | 60.32 | 66.11 | 42.45 | 53.05 | 98.00 | 3.72 | 31.40 | 27.16 | 93.28 (100) | 40 | 0 | **55%** |
| `nuclear` | `pin_atg` | `atg_fp64_gemm_batched_ref` | 1 | 1,912.9 | 83.44 | 12.75 | 5.33 | 26.61 | 100.00 | 0.00 | 32.00 | 30.18 | 97.03 (100) | 37 | 0 | **70%** |
| `nuclear` | `pin_atg` | `atg_ozaki_gemm_batched_s8_f64` | 3 | 1,316.6 | 87.91 | 14.93 | 0.94 | 21.83 | 100.00 | 0.00 | 32.00 | 30.30 | 93.32 (100) | 37 | 0 | **82%** |
| `nuclear` | `pin_atg` | `atg_ozaki_gemm_tiled_s8_f64` | 3 | **4,206.7** | 32.08 | 26.44 | **72.06** | 0.90 | 99.51 | 114.76 | 30.93 | 25.72 | 78.11 (83.3) | 48 | 0 | **49%** |
| `nuclear` | `pin_atg` | `sp3_reconstruct_pins_f64` | 1 | 24.3 | 65.91 | 16.34 | 67.35 | 45.84 | 97.04 | 1.54 | 31.60 | 28.50 | 77.37 (100) | 30 | 0 | 7% |
| `nuclear` | `spmv` | `sp3_compact_extract_diag_inv_f32` | 1 | 65.3 | 69.46 | 39.94 | 27.71 | 35.79 | 100.00 | 0.00 | 32.00 | 30.77 | 85.40 (100) | 22 | 0 | **75%** |
| `nuclear` | `spmv` | `sp3_compact_spmv_dot_alpha_f64` | 1 | 183.1 | 42.86 | 80.55 | 47.61 | 37.59 | **75.67** | 95.58 | 25.82 | 22.97 | 93.85 (100) | 40 | 0 | **68%** |
| `nuclear` | `spmv` | `sp3_compact_spmv_f64` | 1 | 173.6 | 35.26 | **86.21** | 45.29 | 39.93 | **60.83** | 150.52 | 22.28 | 21.44 | 89.01 (100) | 40 | 0 | **68%** |
| `nuclear` | `th` | `subchannel_axial_march_block_f64` | 2 | **485,700.1** | 80.16 | 0.06 | 16.97 | 2.09 | 93.43 | **57,762.47** | **17.06** | 16.02 | 46.62 (66.7) | 64 | **95,612** | **58%** |
| `nuclear` | `th` | `subchannel_pin_tdma_f64` | 2 | **731,270.7** | 81.25 | 8.70 | **58.91** | 2.40 | 99.97 | 386.67 | 31.04 | 29.91 | **27.18** (33.3) | 128 | 0 | 19% |

> **Notes on Table 3b:**
> 1. `Branch Eff = 0.00%` paired with `Div Br = 0.00` denotes **branchless predicated kernels** (zero branch instructions emitted by `ptxas`), **not** warp divergence.
> 2. In `ncu_astro_galaxy.csv`, `--launch-count 16` was completely consumed by `1 × galaxy_lbvh_karras_ranges` + `15 × galaxy_lbvh_merge_depth` — directly proving per-level launch fragmentation. `galaxy_tree_accel`, `galaxy_sph_*`, and `galaxy_volrt_*` should be captured with a separate filtered `--launch-skip` pass after implementing the single-pass atomic AABB merge.

### 3c. Hardened `ptxas` (`sm_89`, `--fmad=false`) Spill Audit & NSYS Timeline
- **`ptxas` Audit:** **19/22 `.cu` files** (`100%` of `atome-mc`, `atome-continuous-mc`, `atome-astro`, plus `atg_int8_kernels.cu`, `sp3_bsr_kernels.cu`, `moc_2d_kernels.cu`) hit **`0/0 B` spill**.
- **3 Remaining `atome-cuda` Spills (+1 heavy stack frame):**
  1. `cmfd_resident.cu::coarse_bicgstab_1block_f64`: `72/144 B` spill, `72 B` stack, `80` regs.
  2. `cram16_batched.cu::cram16_batched_ipf_f64`: `56/288 B` spill, `40 B` stack, `72` regs.
  3. `subchannel_th.cu::subchannel_axial_march_block_f64`: `48/48 B` spill, `48 B` stack, `48` regs (and **`95,612` live JIT spill requests** in NCU with default flags!). Twin `subchannel_axial_march_scaled_block_f64` compiles at `64` regs / `0/0 B` spill.
  4. `subchannel_th.cu::subchannel_pin_tdma_f64`: `0/0 B` spill, **`2,304 B` per-thread stack frame**, `128` regs.
- **NSYS Kernel Time Breakdown (`stage2_nuclear_nsys.log`):**
  - `subchannel_pin_tdma_f64`: **`47.2%`** (`3,549.0 ms` across 12 launches)
  - `subchannel_axial_march_block_f64`: **`30.8%`** (`2,318.0 ms` across 12 launches) → **combined `78.0%` of all GPU kernel time!**
  - `sp3_compact_pcg_init_res_precond_f32_f64`: `3.4%` (`256.9 ms`, 1,128 launches)
  - `sp3_compact_spmv_dot_alpha_f64`: `3.1%` (`231.1 ms`, 6,072 launches)
  - `sp3_pcg_xr_precond_dots_beta_f32_f64`: `2.0%` (`148.5 ms`, 6,066 launches)
- **NSYS Memcpy Overhead:**
  - H2D: **`810.7 ms`** (`63.4%` of memcpy time, `489` calls, `4.09 GB` total)
  - D2H: **`378.2 ms`** (`29.6%` of memcpy time, **`2,648` calls**, `1.28 GB` total)
  - Combined PCIe sync/transfer = **`1.19 s`** — larger than the entire `<=1.00 s` `spx33g_sp3` budget.

---

## 4. Detailed Root-Cause Analysis & Exact Fix Blueprints

### P0-1 (`atome-astro`): `stars_tde_trace` — 167 Billion Redundant Trig Ops/Frame
- **File:** [stars_rt.cu#L1097-L1205](file:///Users/ugo/Info_projet_perso/atome-project/atome-astro/crates/atome-astro-stars/kernels/stars_rt.cu#L1097-L1205)
- **Evidence:** `17,696 ms` @ 1080p (`0.117 mrays/s`), `SM=84.95%`, `DRAM=0.00%`, `L1 Miss=0.02%`, `Occ=16.08%`, `156` regs. When the voxel fallback triggers, the inner `for (kn = 0; kn < 72; ++kn)` loop sits inside the `280`-step ray marcher and recomputes `s_sin(t*pi)`, `s_sin(ps*1.1)`, `s_cos(ps)`, `s_sin(ps)` for all 72 static stream knots at every ray step of every pixel (~`1920×1080×280×72×4 ≈ 1.67×10¹¹` FP64 trig evaluations per frame!).
- **Fix:**
  1. Precompute the 72 static knots `(xk, yk, zk, inv_ws2, cut_r2, ht)` once per threadblock into `__shared__` memory (~2.8 KB) or a small constant/RO buffer indexed by `(spin, beta)`.
  2. Precompute a tight stream AABB and skip the 72-knot loop whenever `(xm, ym, zm)` lies outside it.
  3. Add `__launch_bounds__(256, 2)` or reduce intermediate FP64 live variables to bring regs `156 → <=96` (`Occ 16% → 33%+`).
- **Expected Gain:** **20×–60×** (`17.7 s → 0.3–0.8 s` @ 1080p; Est. 18K `1,934 s → ~35–90 s`).

### P0-2 (`atome-nuclear`): Subchannel TH (`axial_march` + `pin_tdma`) — 78% of Total GPU Time
- **File:** [subchannel_th.cu#L313](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-cuda/kernels/subchannel_th.cu#L313), [#L387](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-cuda/kernels/subchannel_th.cu#L387), [#L993](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-cuda/kernels/subchannel_th.cu#L993), [#L1562-L1830](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-cuda/kernels/subchannel_th.cu#L1562-L1830)
- **Evidence:** Together `subchannel_pin_tdma_f64` (`501.6 ms` MOX, `47.2%` NSYS) and `subchannel_axial_march_block_f64` (`344.0 ms` MOX, `30.8%` NSYS) consume **78.0% of all GPU kernel time** at `<0.5 GB/s`. `axial_march` suffers **`95,612` live spill requests**, `57,762` divergent branches, `17.06/32` active threads/warp, and `58%` excessive sectors. `pin_tdma` burns a **`2,304 B` local stack frame** and `128` regs (`27.18%` occ, `58.91%` L1 miss vs `2.40%` L2 miss).
- **Fix:**
  1. Replace fixed per-thread local arrays in Thomas TDMA with minimal streaming `c_prime`/`d_prime` (or shared-memory scratch per warp) to collapse `2,304 B → ~0 B` stack and `128 → <=64` regs.
  2. Hoist constant `pow(b_pct, 3.265)` outside axial/Picard loops; verify/replace inner `pow(t_gas, 0.7085)` and `pow(pe, 0.3)` with precision-verified `exp(c * log(x))` (eliminating `__internal_accurate_pow` software calls).
  3. Transpose/coalesce `pin_power_w` and subchannel CSR access patterns so warps read contiguous axial/pin slices (cuts `58%` excessive sectors and `58.9%` L1 misses).
  4. Align `__launch_bounds__` with `subchannel_axial_march_scaled_block_f64` (`64` regs, `0/0 B` spill) to drop all `95,612` live spills to `0`.
- **Expected Gain:** **4×–10×** (`846 ms → ~85–200 ms`).

### P0-3 (`atome-nuclear` + `atome-mc`): Continuous-MC Divergence, Sort Overhead & Host Bank Thrashing
- **Files:** [collision.cu#L648-L740](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-continuous-mc/kernels/collision.cu#L648-L740), [advance_track.cu#L560](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-continuous-mc/kernels/advance_track.cu#L560)
- **Evidence:** On GPU (`spx100k`), `collision_ce` runs at **`10.53/32` active threads/warp** (two-thirds of every warp returns early on `lane_route[lane] != k_route_collision`), with `34%` excessive sectors, `60.5%` L1 / `59.0%` L2 miss. `advance_track_and_tally` hits `75.3%` L1 / `61.8%` L2 miss. Per-round `order=energy` radix sort makes `spx-cmp-het` 1M **2.06× slower** than `order=stable` (`1.13M` vs `2.32M p/s`). On CPU, `continuous_mc_godiva` wastes `34.6%` discarded uops (`1.99` Br MPKI) and L1D total triples `2.11 → 6.70 MPKI` at `4t` (false sharing on tallies → `8T` caps at `2.41×`). `mc_cuda_bench_host` hits `37.30` L1D MPKI and **`28.27` dTLB MPKI**.
- **Fix:**
  1. Compact a dedicated `collision_queue` inside `build_round_flags` (eliminates early-return warp waste: `10.5 → ~30/32` active threads/warp).
  2. Default to `order=stable` when XS tables fit L2 (or sort every `K=8–16` rounds on full ENDF).
  3. Pad CPU per-thread tallies to 128 B cache lines (Apple M2 line size) and group host `ParticleBank` into AoSoA tiles to kill `28.27` dTLB MPKI.
- **Expected Gain:** **2×–3×** GPU & CPU.

### P1-1 (`atome-astro`): `grrt_kerr_step` — Uncompacted Warps & `_noinline` Register Bloat
- **File:** [grrt_kerr.cu#L1734](file:///Users/ugo/Info_projet_perso/atome-project/atome-astro/crates/atome-astro-rt/kernels/grrt_kerr.cu#L1734)
- **Evidence:** `SM=1.33%`, `Occ=6.43%`, `186` regs, `208 B` stack frame (5 `_noinline` helpers in `ptxas`), **`10.07/32` active threads/warp**; `kerr_grrt_1080p` takes `30.95 s`.
- **Fix:** Compact active rays every `16–32` steps; inline the hot RK4 step with `__launch_bounds__(128, 2)` (`<=128` regs); move background shading to FP32.
- **Expected Gain:** **3×–5×** (`30.9 s → ~6–10 s` @ 1080p).

### P1-2 (`atome-nuclear`): SP3 / CRAM / CMFD / PCIe / ATG Cluster
- **Files:** [sp3_bsr_kernels.cu#L2108](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-cuda/kernels/sp3_bsr_kernels.cu#L2108), [cram16_batched.cu#L185](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-cuda/kernels/cram16_batched.cu#L185), [cmfd_resident.cu#L1102](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-cuda/kernels/cmfd_resident.cu#L1102), [atg_int8_kernels.cu#L253](file:///Users/ugo/Info_projet_perso/atome-project/atome-nuclear/crates/atome-cuda/kernels/atg_int8_kernels.cu#L253)
- **Evidence & Fixes:**
  1. **PCIe + Precond (`spx33g_sp3` `2.72 s → <=1.00 s`):** Default `f32` precond (`1.66×` on `pcg_1g`, `-96 MiB`, `0.000000 pcm` diff); make CMFD/convergence checks device-resident to remove `1.19 s` of `489` H2D + `2,648` D2H copies.
  2. **`sp3_compact_spmv_f64`:** `DRAM=86.2%`, **68% excessive sectors**, **60.8% branch eff** (`22.28/32` active), CPU **29.1 L1D load MPKI** → Morton/RCM cell reordering + split uniform interior vs boundary rows.
  3. **`cram16_batched_ipf_f64`:** **`8.30%` occ** (`0.0` full waves on L4), `51.3%` L1 miss, `56/288 B` spill → 16-thread / warp-per-zone parallelism (`256` blocks across 58 SMs) + remove spill (**3×–6×**).
  4. **`coarse_bicgstab_1block_f64`:** Eliminate final `72/144 B` spill → **22/22 `.cu` files 0-spill**.
  5. **`atg_ozaki_gemm_tiled_s8_f64`:** `72.1%` L1 miss, `49%` excessive sectors (`4.21 ms` vs `batched_s8` `1.32 ms`) → dispatch `dp4a` for `N<=33` (`1.95×` @ `s4`) and pad SMEM tiles `+1` col.

### P1-3 (`atome-astro`): Galaxy LBVH Build Fragmentation & Branch Misprediction
- **Files:** [galaxy_lbvh_build.cu#L232](file:///Users/ugo/Info_projet_perso/atome-project/atome-astro/crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu#L232), [#L1105](file:///Users/ugo/Info_projet_perso/atome-project/atome-astro/crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu#L1105), [galaxy_tree.cu#L381](file:///Users/ugo/Info_projet_perso/atome-project/atome-astro/crates/atome-astro-galaxy/kernels/galaxy_tree.cu#L381)
- **Evidence:** CPU #1 branch mispredictor (**4.771 Br MPKI, 25.7% discarded**) + **18.72 L1D load MPKI**. GPU: `karras_ranges` (`82.9%` br eff, `37%` excessive sectors) + **15 separate `merge_depth` launches** (`54.9%` L1 / `64.0%` L2 miss, `57%` excessive sectors, `Occ=13.5%`, `10.7/32` active). `lbvh_quad_f32` regresses on GPU (`56.9` vs `46.0 ms` @ 65k).
- **Fix:** Replace 15 level-by-level `merge_depth` launches with a single Karras bottom-up atomic-counter pass; 64 B aligned node layout; branchless common-prefix search; profile `galaxy_tree_accel_quad_f32`, SPH, and VolRT in a dedicated filtered NCU pass once merged.

### P2-1 (`atome-astro`): Remaining Stars Kernels (`photosphere`, `pulsar`, `supernova`)
- **File:** [stars_rt.cu#L1255](file:///Users/ugo/Info_projet_perso/atome-project/atome-astro/crates/atome-astro-stars/kernels/stars_rt.cu#L1255) (`1255`, `1513`, `1917`)
- **Evidence:** `SM=81–84%`, `DRAM=0.00%`, `136–146` regs, `Occ=11–15%`: pure FP64 compute saturation on 1:64 Ada L4.
- **Fix:** Switch procedural FBM noise/shading (`s_fbm_vnoise3`) to FP32 while keeping geodesic/optics integration in FP64 where oracle-checked. Expected: **3×–10×** @ 1080p.

### P2-2 (`atome-ndgen` + `atome-core`): OxCaml Allocation Churn & SIMD `tdma_solve`
- **Evidence:** `ndgen` already achieves **5.79 IPC** (`69.3%` useful), but `broadr_point_sigma1_64` and `groupr_collapse_ecco33_pu241` allocate `3.16M–3.51M` minor words. `core::tdma_solve` is `60.4%` processing-bound (`0.158` L1D MPKI).
- **Fix:** Reuse `Local_` workspace buffers in OxCaml `broadr`/`groupr`; add 4/8-wide SIMD batched CPU `tdma_solve`. Expected: **1.3×–2×**.

---

## 5. Recommended Execution Waves & Verification Gates

1. **Wave 1 (P0 Quick Massive Wins):**
   - `atome-astro`: `stars_tde_trace` shared-memory knot precompute + AABB reject (`17.7 s → <0.8 s`).
   - `atome-nuclear`: `subchannel_th.cu` streaming Thomas TDMA + hoisted `pow` + coalesced CSR + 0 spills (`846 ms → <200 ms`).
   - `atome-nuclear`/`atome-mc`: compacted `collision_queue`, default `order=stable` when XS fits L2, 128 B padded CPU tallies.
   - *Gates:* `ptxas` 0-spill on modified files, 4-tool `compute-sanitizer`, oracle parity (`0` regression / pcm / L2), re-run Apple M2 PMU & L4 NCU.
2. **Wave 2 (P1 Structural & `spx33g <= 1.00 s` Gate):**
   - `atome-nuclear`: default `f32` precond, device-resident CMFD/PCIe elimination, RCM/Morton SP3 ordering, warp-per-zone CRAM, final CMFD 0-spill (**22/22 `.cu` files 0-spill**), `atg_ozaki` `dp4a` dispatch + SMEM padding.
   - `atome-astro`: `grrt_kerr_step` ray compaction + RK4 inlining; `galaxy_lbvh` single-pass atomic merge + aligned nodes.
   - *Gates:* `spx33g_sp3 <= 1.00 s` on L4, `Δk = 0.000000 pcm`, `kerr-parity`, `lbvh-sph-parity`, filtered NCU on `galaxy_tree_accel` / `sph` / `volrt`.
3. **Wave 3 (P2 Polish):**
   - `atome-astro`: FP32 procedural shading in `photosphere`/`pulsar`/`supernova`.
   - `atome-ndgen`/`atome-core`: `Local_` OxCaml workspace reuse + SIMD batched CPU `tdma_solve`.
   - *Gates:* `make test` (`131/131`), `make scorecard` (`PASS=25 FAIL=0`), visual diff check on Stars renders.
