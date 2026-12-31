# Atome CPU Hardware PMU Profile

- **Backend:** `xctrace` (`Darwin arm64`)

| Layer | Workload | Mode | Wall (ms) | IPC | L1D Ld / St / Tot MPKI | dTLB MPKI | Branch MPKI | MemSpec (Raw / MPMI) | TMA (Use / Proc / Del / Disc %) |
| :--- | :--- | :---: | ---: | ---: | :---: | ---: | ---: | :---: | :---: |
| `core` | `csr_transpose` | `fixed_time` | 7560 | **4.71** | 1.67 / 1.29 / 2.95 | 0.003 | 0.829 | 715,194 / 42.1 | 64.0 / 26.6 / 2.0 / 7.4 |
| `core` | `pav_increasing_f64` | `fixed_time` | 6506 | **3.97** | 0.06 / 0.72 / 0.78 | 0.003 | 1.233 | 851,674 / 55.3 | 52.1 / 25.9 / 6.3 / 15.6 |
| `core` | `tdma_solve` | `fixed_time` | 6515 | **2.58** | 0.05 / 0.11 / 0.16 | 0.004 | 1.284 | 549,827 / 54.5 | 33.1 / 60.0 / 1.3 / 5.6 |
| `core` | `tdma_solve_batch4` | `fixed_time` | 6243 | **5.09** | 0.03 / 0.06 / 0.09 | 0.002 | 0.665 | 542,589 / 28.4 | 66.7 / 26.0 / 1.4 / 5.8 |
| `mc` | `mc_cuda_bench_host` | `fixed_work` | 5108 | **4.41** | 6.07 / 32.25 / 38.32 | 0.379 | 0.102 | 256 / 0.2 | 57.6 / 39.5 / 2.0 / 0.9 |
| `nuclear` | `spmv_fine` | `fixed_time` | 15975 | **2.49** | 30.85 / 6.87 / 37.72 | 0.422 | 0.203 | 112,188 / 5.9 | 42.3 / 32.1 / 13.1 / 12.5 |
| `nuclear` | `ic0_fine` | `fixed_time` | 17881 | **2.82** | 13.23 / 2.67 / 15.91 | 0.219 | 0.164 | 252,477 / 6.0 | 44.2 / 28.9 / 13.3 / 13.6 |
| `nuclear` | `pcg_fine` | `fixed_time` | 45985 | **2.68** | 8.84 / 6.27 / 15.12 | 0.457 | 0.344 | 440,622 / 49.4 | 42.8 / 31.8 / 11.3 / 14.0 |
| `nuclear` | `tdma_fine` | `fixed_time` | 7954 | **4.42** | 0.02 / 0.00 / 0.02 | 0.003 | 0.118 | 65,018 / 6.6 | 57.9 / 38.6 / 2.8 / 0.7 |
| `nuclear` | `continuous_mc_godiva_1t` | `fixed_work` | 5110 | **3.40** | 2.13 / 0.66 / 2.79 | 0.623 | 1.799 | 61,194 / 36.0 | 46.4 / 21.8 / 3.4 / 28.4 |
| `nuclear` | `continuous_mc_godiva_4t` | `fixed_work` | 5168 | **3.38** | 1.89 / 1.10 / 2.99 | 0.934 | 1.829 | 67,718 / 39.4 | 45.4 / 23.5 / 4.0 / 27.1 |
| `ndgen` | `ndgen_kernels_pu241` | `fixed_time` | 17898 | **5.78** | 1.27 / 0.55 / 1.82 | 0.009 | 0.334 | 2,208,351 / 10.0 | 69.1 / 19.0 / 7.0 / 5.0 |
| `astro` | `astro_kerr_grrt` | `fixed_work` | 6088 | **2.70** | 0.09 / 0.02 / 0.11 | 0.006 | 0.857 | 939,462 / 169.5 | 37.8 / 53.0 / 2.3 / 6.9 |
| `astro` | `astro_galaxy_lbvh` | `fixed_work` | 5187 | **2.02** | 2.38 / 0.27 / 2.65 | 0.017 | 4.773 | 9,934 / 4.8 | 32.3 / 36.0 / 6.3 / 25.3 |
| `astro` | `astro_stars_bench` | `fixed_work` | 5160 | **3.02** | 0.10 / 0.03 / 0.13 | 0.004 | 0.582 | 10,187 / 0.9 | 44.4 / 49.9 / 2.1 / 3.6 |

_Note: Apple Silicon `xctrace` reports `l1d_load_miss`/`l1d_store_miss`/`l1d_tlb_miss` and `discarded_branch` (`discarded_cond_branch` + `discarded_other_branch`) directly; LLC miss % and total dynamic branch count are Linux `perf`-only counters._

