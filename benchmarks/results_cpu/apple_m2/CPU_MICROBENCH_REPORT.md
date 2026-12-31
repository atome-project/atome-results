# Atome Ecosystem — Full Detailed CPU Microbenchmark Report

- **Timestamp (UTC):** `20261231_021937`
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

| Workload | Scale | Iters | Min (ms) | Median (ms) | P95 (ms) | Max (ms) | Peak RSS (MiB) |
| :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `reconr-check` | `endf_builtin` | 7 | 6.71 | 6.99 | 7.22 | 7.91 | 11.09 |
| `emit-synthetic-ecco33` | `33G_synth` | 7 | 13.96 | 14.42 | 14.79 | 15.45 | 16.81 |
| `emit-synthetic-spx-v15` | `spx_v15_33G` | 7 | 17.59 | 17.85 | 19.06 | 20.73 | 17.61 |
| `inspect-errorr` | `4G_errorr` | 7 | 6.61 | 6.83 | 7.61 | 7.69 | 10.77 |
| `atg-analyze-bundle` | `33G_bundle` | 7 | 16.45 | 17.13 | 17.39 | 18.54 | 20.09 |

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

