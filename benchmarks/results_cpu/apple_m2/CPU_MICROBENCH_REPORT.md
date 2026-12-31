# Atome Ecosystem — Full Detailed CPU Microbenchmark Report

- **Timestamp (UTC):** `20261231_042054`
- **CPU:** `Apple M2` (`8` phys / `8` log cores, L1D `65536` B, L2 `4194304` B, RAM `24.0 GiB`)
- **Toolchain:** `rustc 1.100.1 (20ddd0171 2026-11-25)` | `RUSTFLAGS=-C target-cpu=native`

## 1. Layer 1 — `atome-core` (Criterion `kernel_bench`)

| Benchmark | Median (ns) | 95% CI Low (ns) | 95% CI High (ns) | Mean (ns) | Std Dev (ns) |
| :--- | ---: | ---: | ---: | ---: | ---: |
| `csr_transpose` | 13069.66 | 13052.45 | 13093.00 | 13182.15 | 836.22 |
| `hex_ring_coords` | 3640.60 | 3636.80 | 3644.21 | 3657.06 | 90.05 |
| `pav_increasing_f64` | 4627.76 | 4610.34 | 4638.63 | 4800.79 | 863.08 |
| `tdma_solve` | 2368.81 | 2366.26 | 2371.64 | 2376.18 | 36.15 |

## 2. Layer 2 — `atome-mc` (`mc_cuda_bench` host emulation)

| Kernel | Scale | Median (ms) | Throughput | Memory | Digest |
| :--- | :---: | ---: | ---: | :---: | :--- |
| `bank_push` | `n=65536` | 2.208 | 29.68 M/s | 96 B/p | `0x933ac20000000020` |
| `bank_compact_into` | `n=65536` | 0.348 | 188.10 M/s | 96 B/p | `0x933ac20000000020` |
| `bank_push` | `n=262144` | 6.299 | 41.61 M/s | 96 B/p | `0x3a75e88000000000` |
| `bank_compact_into` | `n=262144` | 1.547 | 169.50 M/s | 96 B/p | `0x3a75e88000000000` |
| `canonical_reduce_f64` | `262144 lanes` | 0.134 | 1954.48 M/s (15.64 GB/s) | — | — |
| `reduce_tallies` | `262144 x 8` | 1.137 | 1844.66 M/s (14.76 GB/s) | — | — |

## 3. Layer 3 — `atome-nuclear` & `atome-sfr-bench`

### 3a. Micro-Kernels (Fast)

| Kernel | Calls | Total (ms) | µs/call | Detail |
| :--- | ---: | ---: | ---: | :--- |
| `spmv` | 1062080 | 1176.84 | 1.11 | cells=252 | 4.40 ns/cell | 227.4 Mcells/s |
| `ic0` | 662080 | 1307.16 | 1.97 | fwd_L=41.9% bwd_Lt=58.1% | 127.6 Mcells/s |
| `pcg` | 81910 | 1773.83 | 21.66 | 14.0 it/call | spmv=25.4% fwd=26.9% bwd=33.4% dot=0.4% axpy=10.4% |
| `tdma` | 262080 | 1323.97 | 5.05 | 16 shells | picard=12.0 it/pin | 197.9 kPins/s |
| `bondarenko` | 662080 | 1308.90 | 1.98 | 4 nuclides x 2 groups | 505.8 kEvals/s |
| `cram` | 51175 | 1906.20 | 37.25 | CRAM-16 IPF (2 zones x 3 nuclides, fixed flux callback) |

### 3b. Micro-Kernels (Fine)

| Kernel | Calls | Total (ms) | µs/call | Detail |
| :--- | ---: | ---: | ---: | :--- |
| `spmv` | 1984 | 2680.74 | 1351.18 | cells=322560 | 4.19 ns/cell | 238.7 Mcells/s |
| `ic0` | 1984 | 2415.77 | 1217.63 | fwd_L=53.8% bwd_Lt=46.2% | 264.9 Mcells/s |
| `pcg` | 120 | 2473.80 | 20614.97 | 154.0 it/call | spmv=27.0% fwd=23.8% bwd=28.3% dot=0.0% axpy=20.5% |
| `tdma` | 262080 | 2638.99 | 10.07 | 32 shells | picard=14.0 it/pin | 99.3 kPins/s |
| `bondarenko` | 862080 | 1694.79 | 1.97 | 4 nuclides x 2 groups | 508.7 kEvals/s |
| `cram` | 65472 | 2534.03 | 38.70 | CRAM-16 IPF (2 zones x 3 nuclides, fixed flux callback) |

### 3c. Multiphysics Solver Profile (Fast `--detail`)

```csv
case,stage,time_ms,pct_case,calls,outer_iters,gmres_iters,pcg_iters
viz,hexz_mesh_build,0.124,14.92,1,0,0,0
viz,hexz_assemble_sp3,0.195,23.40,1,0,0,0
viz,hexz_ic0_build,0.080,9.68,1,0,0,0
viz,hexz_pcg_spmv,0.059,7.07,1,0,0,22
viz,hexz_pcg_precond,0.109,13.13,1,0,0,0
viz,hexz_pcg_vec_other,0.073,8.83,1,0,0,0
viz,rz_mesh_build,0.012,1.39,1,0,0,0
viz,rz_assemble_sp3,0.055,6.61,1,0,0,0
viz,rz_ic0_build,0.026,3.16,1,0,0,0
viz,rz_pcg_spmv,0.014,1.71,1,0,0,15
viz,rz_pcg_precond,0.035,4.23,1,0,0,0
viz,rz_pcg_vec_other,0.022,2.60,1,0,0,0
viz,total,0.831,100.00,1,0,0,37
eigen,mesh_and_xs_setup,0.034,1.02,1,0,0,0
eigen,asm_within_group,0.066,1.97,2,0,0,0
eigen,asm_transpose,0.000,0.00,2,0,0,0
eigen,asm_precond_build,0.503,15.04,2,0,0,0
eigen,asm_scatter_t,0.003,0.10,1,0,0,0
eigen,fwd_pcg_spmv,0.089,2.66,88,15,41,88
eigen,fwd_pcg_precond,0.875,26.18,88,0,0,0
eigen,fwd_pcg_vec_other,0.352,10.53,88,0,0,0
eigen,fwd_scatter_rhs,0.076,2.28,44,0,0,0
eigen,fwd_apply_fiss_loss,0.305,9.14,15,0,0,0
eigen,adj_pcg_spmv,0.117,3.51,118,19,56,118
eigen,adj_pcg_precond,1.162,34.77,118,0,0,0
eigen,adj_pcg_vec_other,0.714,21.38,118,0,0,0
eigen,adj_scatter_rhs,0.100,2.98,59,0,0,0
eigen,adj_apply_fiss_loss,0.413,12.37,19,0,0,0
eigen,normalize_and_kinetics,0.013,0.38,1,0,0,0
eigen,total,3.341,100.00,1,34,97,206
deplete,setup_mesh_bundle,0.044,1.31,1,0,0,0
deplete,bondarenko_xs,0.117,3.52,9,0,0,0
deplete,asm_within_group,0.065,1.96,9,0,0,0
deplete,asm_precond_build,0.283,8.50,9,0,0,0
...
```

### 3d. Continuous-Energy MC CPU Weak Scaling (`icbep-godiva`, toy XS)

| Order | Histories/batch | Active h | k_mean | Rate (p/s) | Wall (s) | Rounds | Est. VRAM (MiB) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `stable` | 10000 | 20000 | 1.110600 | 2109714.0 | 0.009480 | 8 | 1.83 |
| `energy` | 10000 | 20000 | 1.110600 | 2119514.1 | 0.009436 | 8 | 1.83 |
| `stable` | 50000 | 100000 | 1.106040 | 2082584.9 | 0.048017 | 8 | 9.16 |
| `energy` | 50000 | 100000 | 1.106040 | 2094670.4 | 0.047740 | 8 | 9.16 |
| `stable` | 200000 | 400000 | 1.107665 | 2057227.8 | 0.194436 | 8 | 36.62 |
| `energy` | 200000 | 400000 | 1.107665 | 2071614.4 | 0.193086 | 8 | 36.62 |

### 3e. Continuous-Energy MC CPU Thread Scaling (`icbep-godiva`, 100k histories/batch)

| Threads | Wall (s) | Rate (p/s) | Speedup vs 1T | Efficiency (%) |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 0.0965 | 2072097.8 | 1.000x | 100.0% |
| 2 | 0.0641 | 3118977.3 | 1.505x | 75.2% |
| 4 | 0.0436 | 4589950.1 | 2.215x | 55.4% |
| 8 | 0.0400 | 4996362.0 | 2.411x | 30.1% |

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
| `reconr-check` | `endf_builtin` | 7 | 6.14 | 6.31 | 6.41 | 6.47 | 11.09 |
| `emit-synthetic-ecco33` | `33G_synth` | 7 | 13.46 | 13.58 | 13.75 | 13.95 | 16.75 |
| `emit-synthetic-spx-v15` | `spx_v15_33G` | 7 | 16.15 | 16.28 | 16.37 | 16.92 | 17.67 |
| `inspect-errorr` | `4G_errorr` | 7 | 6.11 | 6.55 | 6.67 | 6.84 | 10.77 |
| `atg-analyze-bundle` | `33G_bundle` | 7 | 15.53 | 15.84 | 15.91 | 16.34 | 20.14 |

### 4b. In-Process OxCaml Kernel Microbenchmarks (Real ENDF/B-VIII.0 `Pu-241`)

| Kernel | Scale | Median (µs) | Min (µs) | P95 (µs) | Throughput | GC Alloc (minor/major w) | Detail |
| :--- | :---: | ---: | ---: | ---: | ---: | :---: | :--- |
| `endf_read_tape_pu241` | `324292B` | 629.63 | 628.93 | 630.34 | 515.05 MB/s | 9.19 / 20006.4375 | cards=4267 |
| `endf_parse_float_into_4096` | `4096_fields` | 105.31 | 104.40 | 107.10 | 38.89 Mfloat/s | 1.50 / 0.0000 | zero_alloc fast_endf_float |
| `endf_parse_mf2_pu241` | `pu241` | 67.22 | 67.16 | 67.25 | 14875.94 ops/s | 4672.02 / 1554.8984 | MF=2/MT=151 |
| `endf_parse_mf3_pu241` | `pu241` | 148.02 | 147.75 | 148.35 | 6755.79 ops/s | 50289.05 / 73.2480 | sections=23 |
| `mf2_eval_prepared_u_256` | `256_energies` | 967.30 | 966.44 | 967.56 | 0.26 Meval/s | 1.50 / 0.0000 | zero_alloc prepared SoA |
| `reconr_eval_linear_u_1024` | `12353_knots` | 19.89 | 19.26 | 19.96 | 51.49 Mlookup/s | 0.41 / 0.0000 | zero_alloc float# binary search |
| `purr_uniform_draw_u_4096` | `4096_draws` | 6.68 | 6.57 | 6.78 | 612.82 Mdraw/s | 0.41 / 0.0000 | zero_alloc SplitMix64 int64_u |
| `mf7_eval_sab_u_1024` | `h2o_293K` | 87.11 | 86.40 | 87.65 | 11.76 Meval/s | 0.81 / 0.0000 | zero_alloc S(alpha,beta,T) |
| `mf4_legendre_p_u_4096` | `L=5` | 21.26 | 20.73 | 21.50 | 192.66 Meval/s | 0.41 / 0.0000 | zero_alloc Legendre float# |
| `reconr_pu241_d1` | `12353_knots` | 97004.89 | 96674.92 | 97675.80 | 127.34 kknot/s | 1240739.00 / 344128.0000 | domains=1 err=0.005 |
| `reconr_pu241_d2` | `12353_knots` | 52044.87 | 51815.03 | 52124.02 | 237.35 kknot/s | 712485.00 / 238790.0000 | domains=2 err=0.005 |
| `reconr_pu241_d4` | `12353_knots` | 26900.05 | 26880.98 | 26921.99 | 459.22 kknot/s | 479811.00 / 146085.0000 | domains=4 err=0.005 |
| `reconr_pu241_d8` | `12353_knots` | 20895.00 | 20475.86 | 21631.00 | 591.19 kknot/s | 356867.00 / 236613.0000 | domains=8 err=0.005 |
| `broadr_point_sigma1_64` | `64_points` | 5120.81 | 5114.38 | 5180.61 | 12498.01 pt/s | 3163208.00 / 2362641.0000 | exact SIGMA1 H0..H4 unboxed |
| `broadr_pu241_d1` | `13453_knots` | 102195.02 | 101712.94 | 102885.96 | 131.64 kknot/s | 53724.00 / 425213.0000 | domains=1 0->300K |
| `broadr_pu241_d2` | `13453_knots` | 52760.12 | 52585.84 | 52950.14 | 254.98 kknot/s | 27031.00 / 428971.0000 | domains=2 0->300K |
| `broadr_pu241_d4` | `13453_knots` | 29155.02 | 29073.95 | 29160.98 | 461.43 kknot/s | 14743.00 / 392604.0000 | domains=4 0->300K |
| `broadr_pu241_d8` | `13453_knots` | 22800.92 | 22113.80 | 22814.04 | 590.02 kknot/s | 8149.00 / 414149.0000 | domains=8 0->300K |
| `purr_generate_urr_tables` | `24_knots` | 123392.11 | 123327.02 | 123440.98 | 194.50 tbl/s | 61929.00 / 80802.0000 | 20 bins x 32 ladders |
| `purr_bondarenko_u_4096` | `20_bins` | 84.00 | 82.72 | 85.16 | 48.76 Meval/s | 0.41 / 0.0000 | zero_alloc float# -> #(f#*4) |
| `groupr_collapse_ecco33_pu241` | `33G_P1_3s0` | 4158.02 | 4156.11 | 4260.06 | 240.50 nucl/s | 3506432.00 / 2026.0000 | 13453_knots |
| `thermr_h2o_xmas172` | `172G_P1` | 3564.12 | 3329.99 | 3577.95 | 280.57 mat/s | 168084.00 / 0.0000 | H2O S(a,b) upscatter |
| `heatr_kerma_dpa_1024` | `1024_energies` | 51.12 | 51.07 | 51.62 | 20.03 Meval/s | 2.75 / 0.0000 | KERMA + Lindhard + NRT |
| `tone_pincell_10ring` | `10_rings` | 31617.52 | 31531.10 | 31646.01 | 31.63 grp/s | 56039.00 / 0.0000 | Bickley Ki3 + Tone FP |
| `atg_pav_increasing_1024` | `N=1024` | 10.34 | 9.76 | 11.17 | 96681.24 ops/s | 0.38 / 3283.5781 | matches atome-core Criterion |
| `atg_jacobi_eigen_33x33` | `33x33` | 321.29 | 320.70 | 322.12 | 3112.43 solves/s | 108.00 / 0.0000 | cyclic Jacobi unboxed |
| `atg_bondarenko_4d_compress` | `33G_4D_TT` | 303.20 | 302.84 | 303.48 | 3298.16 nucl/s | 1963.00 / 52499.7500 | rel_eps=1e-4 + PAV |
| `cov_psd_clip_factor_33x33` | `33x33` | 136.98 | 135.68 | 138.42 | 7300.42 mats/s | 189.00 / 0.0000 | PSD clip + Cholesky |
| `errorr_parse_4g` | `7614B` | 26.81 | 26.68 | 32.78 | 283.96 MB/s | 3716.50 / 0.0000 | ERRORR 4G tape |

### 4c. OxCaml Multi-Domain Scaling (`RECONR` & `BROADR` on Real `Pu-241`)

| Kernel | Domains | Knots | Median (ms) | kknots/s | Speedup vs 1D | Efficiency (%) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `reconr_pu241` | 1 | 12353 | 97.005 | 127.34 | 1.000x | 100.0% |
| `reconr_pu241` | 2 | 12353 | 52.045 | 237.35 | 1.864x | 93.2% |
| `reconr_pu241` | 4 | 12353 | 26.900 | 459.22 | 3.606x | 90.2% |
| `reconr_pu241` | 8 | 12353 | 20.895 | 591.19 | 4.642x | 58.0% |
| `broadr_pu241` | 1 | 13453 | 102.195 | 131.64 | 1.000x | 100.0% |
| `broadr_pu241` | 2 | 13453 | 52.760 | 254.98 | 1.937x | 96.8% |
| `broadr_pu241` | 4 | 13453 | 29.155 | 461.43 | 3.505x | 87.6% |
| `broadr_pu241` | 8 | 13453 | 22.801 | 590.02 | 4.482x | 56.0% |

## 5. Layer 5 — `atome-astro` (Black Holes, Galaxies & Stars)

### 5a. Black Hole Suite (`bench_blackhole.csv`)

| Benchmark | Backend | Dims | SPP | Steps | Wall (ms) | Throughput |
| :--- | :---: | :---: | ---: | ---: | ---: | ---: |
| `schwarzschild_grrt` | cpu | 256x144 | 4 | 512 | 198.52 | 0.7428 mrays/s |
| `kerr_grrt` | cpu | 256x144 | 4 | 512 | 712.01 | 0.2071 mrays/s |
| `kerr_slowlight_flare` | cpu | 256x144 | 4 | 512 | 833.99 | 0.1768 mrays/s |
| `kerr_grmhd_mad` | cpu | 256x144 | 2 | 512 | 511.68 | 0.1441 mrays/s |
| `kerr_pol_230ghz` | cpu | 128x128 | 1 | 512 | 203.05 | 0.0807 mrays/s |
| `postproc_bloom_ppm` | cpu | 1280x720 | 1 | 0 | 79.01 | 11.6639 mpx/s |

### 5b. Galaxy Suite (`bench_galaxy.csv`)

| Benchmark | Backend | N | Steps | ms/step | Throughput |
| :--- | :---: | ---: | ---: | ---: | ---: |
| `direct_nbody` | cpu | 2048 | 3 | 16.31 | 61.310 steps/s |
| `lbvh_gravity` | cpu | 4096 | 3 | 6.83 | 146.513 steps/s |
| `lbvh_quad_f32_gravity` | cpu | 4096 | 3 | 6.33 | 157.985 steps/s |
| `sph_coupled` | cpu | 2048 | 3 | 4.01 | 249.181 steps/s |
| `karras_build` | cpu | 4096 | 1 | 1.68 | 2442.334 kpart/s |
| `volrt_tiny_320x180` | cpu | 2048 | 1 | 178.04 | 0.324 mrays/s |
| `hubble_splat_720p` | cpu | 4096 | 1 | 511.91 | 1.800 mpx/s |

### 5c. Track E Stars CPU Suite (`stars_cpu_bench.log`)

| Workload | Backend | Dims | Wall (ms) | Throughput (mrays/s) |
| :--- | :---: | :---: | ---: | ---: |
| `tde_stream` | cpu | 256x144 | 43.89 | 0.8398 |
| `pulsar_sly4` | cpu | 256x144 | 77.84 | 0.4736 |
| `star_solar` | cpu | 256x144 | 21.25 | 1.7350 |
| `kilonova_gw170817` | cpu | 256x144 | 75.05 | 0.4912 |

## 6. Hardware PMU Counters (IPC, Cache Misses & Branch Mispredictions)

| Layer | Workload | Backend | IPC | L1D Load MPKI | L1D Total MPKI | dTLB MPKI | LLC Miss % | Branch MPKI | Branch Miss % | Cond / Other Br Miss | Mem Spec Flush | TMA (Use / Proc / Del / Disc %) |
| :--- | :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :---: | ---: | :---: |
| `core` | `csr_transpose` | `xctrace` | **4.679** | 1.545 | 2.768 | 0.005 | — | 0.833 | — | 14,000,545 / 3,361 | 693,355 | 64.5 / 26.2 / 2.3 / 7.0 |
| `core` | `pav_increasing_f64` | `xctrace` | **3.942** | 0.050 | 1.563 | 0.006 | — | 1.217 | — | 18,751,270 / 7,085 | 825,928 | 48.8 / 29.9 / 6.6 / 14.6 |
| `core` | `tdma_solve` | `xctrace` | **2.574** | 0.049 | 0.158 | 0.004 | — | 1.310 | — | 13,193,884 / 6,015 | 538,012 | 33.0 / 60.4 / 1.3 / 5.4 |
| `mc` | `mc_cuda_bench_host` | `xctrace` | **3.034** | 13.644 | 37.300 | 28.272 | — | 0.186 | — | 223,794 / 1,172 | 1,108,387 | 38.5 / 52.3 / 2.7 / 6.5 |
| `nuclear` | `spmv_fine` | `xctrace` | **2.549** | 29.105 | 35.760 | 0.421 | — | 0.206 | — | 3,945,644 / 24,484 | 183,857 | 42.2 / 31.9 / 14.1 / 11.8 |
| `nuclear` | `ic0_fine` | `xctrace` | **2.868** | 12.591 | 15.152 | 0.219 | — | 0.169 | — | 6,929,879 / 58,590 | 207,318 | 43.7 / 28.0 / 15.7 / 12.5 |
| `nuclear` | `pcg_fine` | `xctrace` | **2.728** | 7.168 | 12.904 | 0.215 | — | 0.314 | — | 2,588,952 / 124,992 | 336,253 | 42.2 / 32.4 / 12.7 / 12.7 |
| `nuclear` | `tdma_fine` | `xctrace` | **4.348** | 0.015 | 0.019 | 0.002 | — | 0.117 | — | 1,154,677 / 3,584 | 58,967 | 54.5 / 41.9 / 2.7 / 0.8 |
| `nuclear` | `continuous_mc_godiva_1t` | `xctrace` | **3.031** | 1.489 | 2.113 | 0.251 | — | 1.992 | — | 3,900,599 / 1,814 | 216,389 | 40.3 / 22.0 / 3.1 / 34.6 |
| `nuclear` | `continuous_mc_godiva_4t` | `xctrace` | **2.993** | 2.302 | 6.695 | 0.329 | — | 1.979 | — | 3,912,818 / 2,519 | 222,367 | 40.6 / 23.8 / 2.9 / 32.6 |
| `ndgen` | `ndgen_kernels_pu241` | `xctrace` | **5.792** | 1.282 | 2.199 | 0.009 | — | 0.322 | — | 72,050,378 / 66,621 | 2,223,565 | 69.3 / 19.0 / 6.7 / 4.9 |
| `astro` | `astro_kerr_grrt` | `xctrace` | **1.804** | 0.054 | 0.068 | 0.004 | — | 0.401 | — | 3,149,161 / 3,787 | 10,043 | 29.6 / 67.8 / 0.9 / 1.6 |
| `astro` | `astro_galaxy_lbvh` | `xctrace` | **1.984** | 18.715 | 18.955 | 0.014 | — | 4.771 | — | 12,667,674 / 3,284 | 22,554 | 30.9 / 36.0 / 7.5 / 25.7 |
| `astro` | `astro_stars_bench` | `xctrace` | **3.048** | 0.094 | 0.124 | 0.004 | — | 0.583 | — | 6,764,473 / 4,045 | 11,246 | 44.1 / 50.3 / 2.2 / 3.4 |

