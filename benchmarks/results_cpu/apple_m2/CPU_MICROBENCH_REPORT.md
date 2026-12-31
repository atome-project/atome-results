# Atome Ecosystem — Full Detailed CPU Microbenchmark Report

- **Timestamp (UTC):** `20261231_070144`
- **CPU:** `Apple M2` (`8` phys / `8` log cores, L1D `65536` B, L2 `4194304` B, RAM `24.0 GiB`)
- **Toolchain:** `rustc 1.100.1 (20ddd0171 2026-11-25)` | `RUSTFLAGS=-C target-cpu=native`

## 1. Layer 1 — `atome-core` (Criterion `kernel_bench`)

| Benchmark | Median (ns) | 95% CI Low (ns) | 95% CI High (ns) | Mean (ns) | Std Dev (ns) |
| :--- | ---: | ---: | ---: | ---: | ---: |
| `csr_transpose` | 13177.97 | 13165.10 | 13188.83 | 13357.07 | 770.37 |
| `hex_ring_coords` | 3692.15 | 3688.41 | 3700.65 | 3711.41 | 71.21 |
| `pav_increasing_f64` | 4670.60 | 4655.16 | 4678.03 | 4714.97 | 239.28 |
| `tdma_solve` | 2432.30 | 2422.47 | 2443.92 | 2593.86 | 706.79 |
| `tdma_solve_batch4` | 3128.26 | 3125.75 | 3131.68 | 3256.48 | 780.97 |

## 2. Layer 2 — `atome-mc` (`mc_cuda_bench` host emulation)

| Kernel | Scale | Median (ms) | Throughput | Memory | Digest |
| :--- | :---: | ---: | ---: | :---: | :--- |
| `bank_push` | `n=65536` | 1.133 | 57.82 M/s | 96 B/p | `0x933ac20000000020` |
| `bank_compact_into` | `n=65536` | 0.363 | 180.46 M/s | 96 B/p | `0x933ac20000000020` |
| `bank_push` | `n=262144` | 2.726 | 96.16 M/s | 96 B/p | `0x3a75e88000000000` |
| `bank_compact_into` | `n=262144` | 0.920 | 285.03 M/s | 96 B/p | `0x3a75e88000000000` |
| `canonical_reduce_f64` | `262144 lanes` | 0.142 | 1842.84 M/s (14.74 GB/s) | — | — |
| `reduce_tallies` | `262144 x 8` | 1.109 | 1890.89 M/s (15.13 GB/s) | — | — |

## 3. Layer 3 — `atome-nuclear` & `atome-sfr-bench`

### 3a. Micro-Kernels (Fast)

| Kernel | Calls | Total (ms) | µs/call | Detail |
| :--- | ---: | ---: | ---: | :--- |
| `spmv` | 1062080 | 1199.34 | 1.13 | cells=252 | 4.48 ns/cell | 223.2 Mcells/s |
| `ic0` | 662080 | 1261.30 | 1.91 | fwd_L=41.8% bwd_Lt=58.2% | 132.3 Mcells/s |
| `pcg` | 81910 | 1757.22 | 21.45 | 14.0 it/call | spmv=26.7% fwd=26.0% bwd=32.5% dot=0.4% axpy=10.8% |
| `tdma` | 262080 | 1330.26 | 5.08 | 16 shells | picard=12.0 it/pin | 197.0 kPins/s |
| `bondarenko` | 662080 | 1346.33 | 2.03 | 4 nuclides x 2 groups | 491.8 kEvals/s |
| `cram` | 25575 | 1026.60 | 40.14 | CRAM-16 IPF (2 zones x 3 nuclides, fixed flux callback) |

### 3b. Micro-Kernels (Fine)

| Kernel | Calls | Total (ms) | µs/call | Detail |
| :--- | ---: | ---: | ---: | :--- |
| `spmv` | 1984 | 2582.27 | 1301.55 | cells=322560 | 4.04 ns/cell | 247.8 Mcells/s |
| `ic0` | 1984 | 2383.33 | 1201.28 | fwd_L=53.9% bwd_Lt=46.1% | 268.5 Mcells/s |
| `pcg` | 120 | 2152.11 | 17934.27 | 154.0 it/call | spmv=24.7% fwd=21.5% bwd=27.8% dot=0.0% axpy=25.6% |
| `tdma` | 262080 | 2641.34 | 10.08 | 32 shells | picard=14.0 it/pin | 99.2 kPins/s |
| `bondarenko` | 862080 | 1694.98 | 1.97 | 4 nuclides x 2 groups | 508.6 kEvals/s |
| `cram` | 65472 | 2526.48 | 38.59 | CRAM-16 IPF (2 zones x 3 nuclides, fixed flux callback) |

### 3c. Multiphysics Solver Profile (Fast `--detail`)

```csv
case,stage,time_ms,pct_case,calls,outer_iters,gmres_iters,pcg_iters
viz,hexz_mesh_build,0.104,10.73,1,0,0,0
viz,hexz_assemble_sp3,0.230,23.61,1,0,0,0
viz,hexz_ic0_build,0.108,11.09,1,0,0,0
viz,hexz_pcg_spmv,0.069,7.10,1,0,0,22
viz,hexz_pcg_precond,0.145,14.91,1,0,0,0
viz,hexz_pcg_vec_other,0.098,10.04,1,0,0,0
viz,rz_mesh_build,0.016,1.62,1,0,0,0
viz,rz_assemble_sp3,0.056,5.72,1,0,0,0
viz,rz_ic0_build,0.037,3.79,1,0,0,0
viz,rz_pcg_spmv,0.016,1.61,1,0,0,15
viz,rz_pcg_precond,0.039,3.97,1,0,0,0
viz,rz_pcg_vec_other,0.025,2.59,1,0,0,0
viz,total,0.972,100.00,1,0,0,37
eigen,mesh_and_xs_setup,0.033,0.95,1,0,0,0
eigen,asm_within_group,0.030,0.86,2,0,0,0
eigen,asm_transpose,0.000,0.00,2,0,0,0
eigen,asm_precond_build,0.607,17.42,2,0,0,0
eigen,asm_scatter_t,0.013,0.37,1,0,0,0
eigen,fwd_pcg_spmv,0.089,2.55,88,15,41,88
eigen,fwd_pcg_precond,0.882,25.31,88,0,0,0
eigen,fwd_pcg_vec_other,0.399,11.46,88,0,0,0
eigen,fwd_scatter_rhs,0.075,2.16,44,0,0,0
eigen,fwd_apply_fiss_loss,0.306,8.79,15,0,0,0
eigen,adj_pcg_spmv,0.118,3.39,118,19,56,118
eigen,adj_pcg_precond,1.168,33.54,118,0,0,0
eigen,adj_pcg_vec_other,0.751,21.56,118,0,0,0
eigen,adj_scatter_rhs,0.101,2.89,59,0,0,0
eigen,adj_apply_fiss_loss,0.423,12.15,19,0,0,0
eigen,normalize_and_kinetics,0.024,0.69,1,0,0,0
eigen,total,3.483,100.00,1,34,97,206
deplete,setup_mesh_bundle,0.040,1.18,1,0,0,0
deplete,bondarenko_xs,0.138,4.10,9,0,0,0
deplete,asm_within_group,0.079,2.36,9,0,0,0
deplete,asm_precond_build,0.290,8.64,9,0,0,0
...
```

### 3d. Continuous-Energy MC CPU Weak Scaling (`icbep-godiva`, toy XS)

| Order | Histories/batch | Active h | k_mean | Rate (p/s) | Wall (s) | Rounds | Est. VRAM (MiB) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `stable` | 10000 | 20000 | 1.110600 | 1522026.6 | 0.013140 | 8 | 1.83 |
| `energy` | 10000 | 20000 | 1.110600 | 1886288.1 | 0.010603 | 8 | 1.83 |
| `stable` | 50000 | 100000 | 1.106040 | 2355627.0 | 0.042452 | 8 | 9.16 |
| `energy` | 50000 | 100000 | 1.106040 | 2836507.3 | 0.035255 | 8 | 9.16 |
| `stable` | 200000 | 400000 | 1.107665 | 2677760.0 | 0.149379 | 8 | 36.62 |
| `energy` | 200000 | 400000 | 1.107665 | 2710362.2 | 0.147582 | 8 | 36.62 |

### 3e. Continuous-Energy MC CPU Thread Scaling (`icbep-godiva`, 100k histories/batch)

| Threads | Wall (s) | Rate (p/s) | Speedup vs 1T | Efficiency (%) |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 0.0734 | 2726340.2 | 1.000x | 100.0% |
| 2 | 0.0398 | 5021340.7 | 1.842x | 92.1% |
| 4 | 0.0225 | 8900162.4 | 3.265x | 81.6% |
| 8 | 0.0197 | 10136740.6 | 3.718x | 46.5% |

### 3f. ATG 5-Insight CPU Summary (`atg_vs_wave4_summary.csv`)

| Insight | Metric | Wave 4 Baseline | ATG Result | Verdict |
| :--- | :--- | :--- | :--- | :---: |
| `Insight 1 (INT8->i64->FP64)` | CPU Ozaki S=8 parity | FP64 exact (CPU mode) | err=4.25e-16 (run on G4 for speed) | **CERTIFIED_PARITY** |
| `Insight 2 (SN P3 ATG-TT)` | weighted eps=1e-5 angular flux | 5.21 GiB dense | 1.13x (5.21 GiB) | dk=0.000 pcm | **TUNE_EPS** |
| `Insight 3 (ATG-Screened BEPU)` | Wilks max recall (N=93, p=60) | 93 exact solves | 59 exact solves | recall=1 | **CERTIFIED_FAST** |
| `Insight 4 (Bondarenko 4D PAV-TT)` | 10 nuclides, 33G (CSR scatter kept) | 1.00x dense f_factors | best=15.71x | accepted=20 | mono_viol=0 | **PRODUCTION_WIN** |
| `Insight 5 (Trajectory ATG-TT)` | eps=1e-6, b=23 burnup flux | 1.00x dense FP64 | 24.86x compressed | **KEEP_CANDIDATE** |

## 4. Layer 4 — `atome-ndgen` (OxCaml 5.4.0+ox Native)

### 4a. CLI End-to-End Latency & Peak RSS

| Workload | Scale | Iters | Min (ms) | Median (ms) | P95 (ms) | Max (ms) | Peak RSS (MiB) |
| :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `reconr-check` | `endf_builtin` | 7 | 6.50 | 7.07 | 7.57 | 7.93 | 11.09 |
| `emit-synthetic-ecco33` | `33G_synth` | 7 | 14.12 | 14.47 | 15.00 | 15.04 | 16.78 |
| `emit-synthetic-spx-v15` | `spx_v15_33G` | 7 | 17.04 | 17.49 | 17.97 | 19.06 | 17.66 |
| `inspect-errorr` | `4G_errorr` | 7 | 6.53 | 6.60 | 6.65 | 6.68 | 10.77 |
| `atg-analyze-bundle` | `33G_bundle` | 7 | 16.38 | 17.72 | 18.01 | 18.52 | 20.06 |

### 4b. In-Process OxCaml Kernel Microbenchmarks (Real ENDF/B-VIII.0 `Pu-241`)

| Kernel | Scale | Median (µs) | Min (µs) | P95 (µs) | Throughput | GC Alloc (minor/major w) | Detail |
| :--- | :---: | ---: | ---: | ---: | ---: | :---: | :--- |
| `endf_read_tape_pu241` | `324292B` | 654.48 | 652.32 | 655.15 | 495.49 MB/s | 9.19 / 20006.4375 | cards=4267 |
| `endf_parse_float_into_4096` | `4096_fields` | 107.81 | 107.59 | 108.51 | 37.99 Mfloat/s | 1.50 / 0.0000 | zero_alloc fast_endf_float |
| `endf_parse_mf2_pu241` | `pu241` | 69.68 | 69.38 | 69.75 | 14351.14 ops/s | 4672.02 / 1554.8984 | MF=2/MT=151 |
| `endf_parse_mf3_pu241` | `pu241` | 147.33 | 146.53 | 147.81 | 6787.65 ops/s | 50289.05 / 73.2480 | sections=23 |
| `mf2_eval_prepared_u_256` | `256_energies` | 968.55 | 964.13 | 972.16 | 0.26 Meval/s | 1.50 / 0.0000 | zero_alloc prepared SoA |
| `reconr_eval_linear_u_1024` | `12353_knots` | 19.49 | 19.19 | 19.54 | 52.53 Mlookup/s | 0.41 / 0.0000 | zero_alloc float# binary search |
| `purr_uniform_draw_u_4096` | `4096_draws` | 6.66 | 6.63 | 6.68 | 614.78 Mdraw/s | 0.41 / 0.0000 | zero_alloc SplitMix64 int64_u |
| `mf7_eval_sab_u_1024` | `h2o_293K` | 87.78 | 87.53 | 87.87 | 11.67 Meval/s | 0.81 / 0.0000 | zero_alloc S(alpha,beta,T) |
| `mf4_legendre_p_u_4096` | `L=5` | 21.37 | 21.28 | 21.43 | 191.63 Meval/s | 0.41 / 0.0000 | zero_alloc Legendre float# |
| `reconr_pu241_d1` | `12353_knots` | 96986.06 | 96939.80 | 97061.16 | 127.37 kknot/s | 1240739.00 / 344136.0000 | domains=1 err=0.005 |
| `reconr_pu241_d2` | `12353_knots` | 52254.92 | 51836.01 | 52832.84 | 236.40 kknot/s | 753727.00 / 148643.0000 | domains=2 err=0.005 |
| `reconr_pu241_d4` | `12353_knots` | 27040.00 | 26986.12 | 27151.11 | 456.84 kknot/s | 479811.00 / 74022.0000 | domains=4 err=0.005 |
| `reconr_pu241_d8` | `12353_knots` | 20814.90 | 20385.03 | 21422.15 | 593.47 kknot/s | 294508.00 / 0.0000 | domains=8 err=0.005 |
| `broadr_point_sigma1_64` | `64_points` | 101.71 | 101.35 | 102.05 | 629270.42 pt/s | 264.00 / 0.0000 | exact SIGMA1 H0..H4 prepared zero_alloc |
| `broadr_pu241_d1` | `13453_knots` | 102686.88 | 102378.13 | 102864.98 | 131.01 kknot/s | 53724.00 / 211617.0000 | domains=1 0->300K |
| `broadr_pu241_d2` | `13453_knots` | 52834.99 | 52693.13 | 52863.84 | 254.62 kknot/s | 27031.00 / 453881.0000 | domains=2 0->300K |
| `broadr_pu241_d4` | `13453_knots` | 29372.93 | 29237.99 | 29493.09 | 458.01 kknot/s | 14743.00 / 427235.0000 | domains=4 0->300K |
| `broadr_pu241_d8` | `13453_knots` | 22957.80 | 22632.12 | 23427.01 | 585.99 kknot/s | 6243.00 / 377569.0000 | domains=8 0->300K |
| `purr_generate_urr_tables` | `24_knots` | 123983.86 | 123756.89 | 124057.05 | 193.57 tbl/s | 61929.00 / 95273.0000 | 20 bins x 32 ladders |
| `purr_bondarenko_u_4096` | `20_bins` | 83.29 | 82.77 | 83.33 | 49.17 Meval/s | 0.41 / 0.0000 | zero_alloc float# -> #(f#*4) |
| `groupr_collapse_ecco33_pu241` | `33G_P1_3s0` | 4007.10 | 3908.87 | 4206.90 | 249.56 nucl/s | 1930972.00 / 1796.0000 | 13453_knots |
| `thermr_h2o_xmas172` | `172G_P1` | 3371.95 | 3324.99 | 3427.03 | 296.56 mat/s | 168084.00 / 0.0000 | H2O S(a,b) upscatter |
| `heatr_kerma_dpa_1024` | `1024_energies` | 51.52 | 51.17 | 51.62 | 19.88 Meval/s | 2.75 / 0.0000 | KERMA + Lindhard + NRT |
| `tone_pincell_10ring` | `10_rings` | 31701.92 | 31575.08 | 31774.52 | 31.54 grp/s | 56039.00 / 0.0000 | Bickley Ki3 + Tone FP |
| `atg_pav_increasing_1024` | `N=1024` | 9.69 | 9.60 | 9.83 | 103221.76 ops/s | 0.38 / 3283.5781 | matches atome-core Criterion |
| `atg_jacobi_eigen_33x33` | `33x33` | 321.64 | 319.50 | 322.32 | 3109.06 solves/s | 108.00 / 0.0000 | cyclic Jacobi unboxed |
| `atg_bondarenko_4d_compress` | `33G_4D_TT` | 306.02 | 304.77 | 306.08 | 3267.73 nucl/s | 1963.00 / 52577.2500 | rel_eps=1e-4 + PAV |
| `cov_psd_clip_factor_33x33` | `33x33` | 136.56 | 136.16 | 136.94 | 7322.55 mats/s | 189.00 / 0.0000 | PSD clip + Cholesky |
| `errorr_parse_4g` | `7614B` | 26.43 | 26.31 | 26.50 | 288.13 MB/s | 3716.50 / 0.0000 | ERRORR 4G tape |

### 4c. OxCaml Multi-Domain Scaling (`RECONR` & `BROADR` on Real `Pu-241`)

| Kernel | Domains | Knots | Median (ms) | kknots/s | Speedup vs 1D | Efficiency (%) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `reconr_pu241` | 1 | 12353 | 96.986 | 127.37 | 1.000x | 100.0% |
| `reconr_pu241` | 2 | 12353 | 52.255 | 236.40 | 1.856x | 92.8% |
| `reconr_pu241` | 4 | 12353 | 27.040 | 456.84 | 3.587x | 89.7% |
| `reconr_pu241` | 8 | 12353 | 20.815 | 593.47 | 4.659x | 58.2% |
| `broadr_pu241` | 1 | 13453 | 102.687 | 131.01 | 1.000x | 100.0% |
| `broadr_pu241` | 2 | 13453 | 52.835 | 254.62 | 1.944x | 97.2% |
| `broadr_pu241` | 4 | 13453 | 29.373 | 458.01 | 3.496x | 87.4% |
| `broadr_pu241` | 8 | 13453 | 22.958 | 585.99 | 4.473x | 55.9% |

## 5. Layer 5 — `atome-astro` (Black Holes, Galaxies & Stars)

### 5a. Black Hole Suite (`bench_blackhole.csv`)

| Benchmark | Backend | Dims | SPP | Steps | Wall (ms) | Throughput |
| :--- | :---: | :---: | ---: | ---: | ---: | ---: |
| `schwarzschild_grrt` | cpu | 256x144 | 4 | 512 | 201.38 | 0.7322 mrays/s |
| `kerr_grrt` | cpu | 256x144 | 4 | 512 | 342.10 | 0.4310 mrays/s |
| `kerr_slowlight_flare` | cpu | 256x144 | 4 | 512 | 838.09 | 0.1759 mrays/s |
| `kerr_grmhd_mad` | cpu | 256x144 | 2 | 512 | 593.94 | 0.1241 mrays/s |
| `kerr_pol_230ghz` | cpu | 128x128 | 1 | 512 | 206.54 | 0.0793 mrays/s |
| `postproc_bloom_ppm` | cpu | 1280x720 | 1 | 0 | 43.07 | 21.3998 mpx/s |

### 5b. Galaxy Suite (`bench_galaxy.csv`)

| Benchmark | Backend | N | Steps | ms/step | Throughput |
| :--- | :---: | ---: | ---: | ---: | ---: |
| `direct_nbody` | cpu | 2048 | 3 | 15.74 | 63.525 steps/s |
| `lbvh_gravity` | cpu | 4096 | 3 | 2.89 | 346.132 steps/s |
| `lbvh_quad_f32_gravity` | cpu | 4096 | 3 | 6.42 | 155.791 steps/s |
| `sph_coupled` | cpu | 2048 | 3 | 2.35 | 425.794 steps/s |
| `karras_build` | cpu | 4096 | 1 | 0.38 | 10841.945 kpart/s |
| `volrt_tiny_320x180` | cpu | 2048 | 1 | 193.74 | 0.297 mrays/s |
| `hubble_splat_720p` | cpu | 4096 | 1 | 518.71 | 1.777 mpx/s |

### 5c. Track E Stars CPU Suite (`stars_cpu_bench.log`)

| Workload | Backend | Dims | Wall (ms) | Throughput (mrays/s) |
| :--- | :---: | :---: | ---: | ---: |
| `tde_stream` | cpu | 256x144 | 45.77 | 0.8055 |
| `pulsar_sly4` | cpu | 256x144 | 116.69 | 0.3159 |
| `star_solar` | cpu | 256x144 | 21.05 | 1.7516 |
| `kilonova_gw170817` | cpu | 256x144 | 74.98 | 0.4916 |

## 6. Hardware PMU Counters (IPC, Cache Misses & Branch Mispredictions)

| Layer | Workload | Backend | IPC | L1D Load MPKI | L1D Total MPKI | dTLB MPKI | LLC Miss % | Branch MPKI | Branch Miss % | Cond / Other Br Miss | Mem Spec Flush | TMA (Use / Proc / Del / Disc %) |
| :--- | :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :---: | ---: | :---: |
| `core` | `csr_transpose` | `xctrace` | **4.705** | 1.667 | 2.954 | 0.003 | — | 0.829 | — | 14,082,479 / 4,277 | 715,194 | 64.0 / 26.6 / 2.0 / 7.4 |
| `core` | `pav_increasing_f64` | `xctrace` | **3.970** | 0.059 | 0.777 | 0.003 | — | 1.233 | — | 18,978,479 / 4,128 | 851,674 | 52.1 / 25.9 / 6.3 / 15.6 |
| `core` | `tdma_solve` | `xctrace` | **2.577** | 0.049 | 0.159 | 0.004 | — | 1.284 | — | 12,946,424 / 4,009 | 549,827 | 33.1 / 60.0 / 1.3 / 5.6 |
| `core` | `tdma_solve_batch4` | `xctrace` | **5.093** | 0.027 | 0.087 | 0.002 | — | 0.665 | — | 12,679,057 / 3,892 | 542,589 | 66.7 / 26.0 / 1.4 / 5.8 |
| `mc` | `mc_cuda_bench_host` | `xctrace` | **4.410** | 6.067 | 38.315 | 0.379 | — | 0.102 | — | 151,208 / 1,297 | 256 | 57.6 / 39.5 / 2.0 / 0.9 |
| `nuclear` | `spmv_fine` | `xctrace` | **2.494** | 30.850 | 37.721 | 0.422 | — | 0.203 | — | 3,843,939 / 24,837 | 112,188 | 42.3 / 32.1 / 13.1 / 12.5 |
| `nuclear` | `ic0_fine` | `xctrace` | **2.824** | 13.233 | 15.906 | 0.219 | — | 0.164 | — | 6,820,919 / 58,066 | 252,477 | 44.2 / 28.9 / 13.3 / 13.6 |
| `nuclear` | `pcg_fine` | `xctrace` | **2.681** | 8.842 | 15.115 | 0.457 | — | 0.344 | — | 2,918,282 / 154,124 | 440,622 | 42.8 / 31.8 / 11.3 / 14.0 |
| `nuclear` | `tdma_fine` | `xctrace` | **4.420** | 0.017 | 0.021 | 0.003 | — | 0.118 | — | 1,162,546 / 4,144 | 65,018 | 57.9 / 38.6 / 2.8 / 0.7 |
| `nuclear` | `continuous_mc_godiva_1t` | `xctrace` | **3.405** | 2.134 | 2.794 | 0.623 | — | 1.799 | — | 3,060,406 / 1,871 | 61,194 | 46.4 / 21.8 / 3.4 / 28.4 |
| `nuclear` | `continuous_mc_godiva_4t` | `xctrace` | **3.379** | 1.895 | 2.992 | 0.934 | — | 1.829 | — | 3,141,924 / 2,514 | 67,718 | 45.4 / 23.5 / 4.0 / 27.1 |
| `ndgen` | `ndgen_kernels_pu241` | `xctrace` | **5.778** | 1.271 | 1.816 | 0.009 | — | 0.334 | — | 73,333,405 / 95,694 | 2,208,351 | 69.1 / 19.0 / 7.0 / 5.0 |
| `astro` | `astro_kerr_grrt` | `xctrace` | **2.698** | 0.089 | 0.109 | 0.006 | — | 0.857 | — | 4,746,321 / 3,365 | 939,462 | 37.8 / 53.0 / 2.3 / 6.9 |
| `astro` | `astro_galaxy_lbvh` | `xctrace` | **2.021** | 2.382 | 2.648 | 0.017 | — | 4.773 | — | 9,875,035 / 3,747 | 9,934 | 32.3 / 36.0 / 6.3 / 25.3 |
| `astro` | `astro_stars_bench` | `xctrace` | **3.017** | 0.099 | 0.130 | 0.004 | — | 0.582 | — | 6,686,228 / 4,783 | 10,187 | 44.4 / 49.9 / 2.1 / 3.6 |

