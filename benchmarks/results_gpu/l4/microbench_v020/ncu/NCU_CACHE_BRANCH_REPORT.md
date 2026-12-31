# Atome 3-Layer GPU NCU Hardware Counter Report

| Layer | Target | Kernel | Launches | Dur (µs) | SM % | DRAM % | L1 Miss % | L2 Miss % | Branch Eff % | Div Br | Active Thr/Warp | Not-Pred-Off | Occ % | Regs | Spills |
| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `astro` | `bh` | `grrt_kerr_step` | 12 | 10347.31 | 1.33 | 0.01 | 3.33 | 5.64 | 96.91 | 4.46 | 10.09 | 9.75 | 6.43 | 216 | 0 |
| `astro` | `galaxy_compute` | `galaxy_sph_cool_sfr` | 1 | 15.62 | 9.31 | 1.52 | 80.00 | 38.77 | 90.68 | 0.16 | 29.39 | 28.66 | 16.05 | 36 | 0 |
| `astro` | `galaxy_compute` | `galaxy_sph_density_h` | 1 | 277470.72 | 10.14 | 0.00 | 46.54 | 0.04 | 82.33 | 8380.59 | 11.00 | 10.57 | 14.09 | 80 | 0 |
| `astro` | `galaxy_compute` | `galaxy_sph_forces` | 1 | 5505.63 | 11.77 | 0.14 | 46.61 | 3.54 | 78.65 | 248.36 | 8.72 | 8.41 | 15.23 | 90 | 0 |
| `astro` | `galaxy_compute` | `galaxy_volrt_composite_sky_f32` | 1 | 1763.90 | 79.36 | 0.61 | 57.25 | 53.29 | 94.16 | 223.26 | 15.59 | 14.99 | 29.47 | 120 | 0 |
| `astro` | `galaxy_compute` | `galaxy_volrt_deposit` | 2 | 121887.44 | 5.08 | 0.02 | 35.52 | 1.61 | 91.00 | 2326.35 | 3.15 | 3.05 | 3.04 | 76 | 0 |
| `astro` | `galaxy_compute` | `galaxy_volrt_majorant` | 2 | 128.03 | 0.56 | 0.09 | 12.54 | 22.89 | 100.00 | 0.00 | 8.21 | 7.91 | 2.21 | 40 | 0 |
| `astro` | `galaxy_compute` | `galaxy_volrt_occ_mask` | 2 | 83.49 | 0.06 | 0.14 | 12.55 | 38.20 | 97.06 | 0.04 | 4.16 | 3.94 | 2.62 | 24 | 0 |
| `astro` | `galaxy_compute` | `galaxy_volrt_render_nested` | 1 | 65079.33 | 76.54 | 0.00 | 0.57 | 17.15 | 98.40 | 908.41 | 19.57 | 18.98 | 26.01 | 128 | 0 |
| `astro` | `galaxy_compute` | `galaxy_volrt_star_attenuate` | 1 | 3191.39 | 51.82 | 0.04 | 2.32 | 34.30 | 99.56 | 7.31 | 27.86 | 26.88 | 16.44 | 92 | 0 |
| `astro` | `galaxy_lbvh` | `galaxy_lbvh_aabb_leaf_full` | 1 | 14.66 | 3.24 | 23.37 | 88.09 | 14.83 | 0.00 | 0.00 | 32.00 | 30.52 | 17.05 | 36 | 0 |
| `astro` | `galaxy_lbvh` | `galaxy_lbvh_bbox_block` | 1 | 12.54 | 21.57 | 11.70 | 97.60 | 86.72 | 93.75 | 1.38 | 28.77 | 27.50 | 18.54 | 30 | 0 |
| `astro` | `galaxy_lbvh` | `galaxy_lbvh_bbox_finalize` | 1 | 10.72 | 0.32 | 0.58 | 24.74 | 24.94 | 93.83 | 0.02 | 27.42 | 25.51 | 13.94 | 72 | 0 |
| `astro` | `galaxy_lbvh` | `galaxy_lbvh_compute_depths` | 1 | 12.45 | 5.11 | 2.10 | 6.76 | 35.48 | 83.20 | 16.11 | 26.48 | 23.68 | 16.66 | 16 | 0 |
| `astro` | `galaxy_lbvh` | `galaxy_lbvh_compute_skip` | 1 | 13.22 | 6.56 | 7.73 | 30.88 | 37.52 | 74.37 | 20.34 | 11.66 | 10.57 | 24.96 | 16 | 0 |
| `astro` | `galaxy_lbvh` | `galaxy_lbvh_init_leaf_links` | 1 | 3.94 | 1.81 | 0.27 | 76.31 | 0.33 | 0.00 | 0.00 | 32.00 | 30.00 | 17.30 | 16 | 0 |
| `astro` | `galaxy_lbvh` | `galaxy_lbvh_init_parents` | 1 | 5.28 | 5.20 | 9.66 | 65.91 | 21.69 | 99.90 | 0.00 | 31.99 | 26.99 | 24.97 | 20 | 0 |
| `astro` | `galaxy_lbvh` | `galaxy_lbvh_karras_ranges` | 1 | 24.90 | 8.64 | 2.01 | 13.12 | 35.23 | 82.94 | 38.87 | 13.07 | 11.58 | 11.96 | 16 | 0 |
| `astro` | `galaxy_lbvh` | `galaxy_lbvh_max_depth` | 1 | 43.17 | 0.07 | 0.65 | 100.00 | 33.03 | 98.97 | 0.03 | 31.81 | 31.61 | 16.66 | 16 | 0 |
| `astro` | `galaxy_lbvh` | `galaxy_lbvh_merge_depth` | 6 | 13.46 | 0.62 | 2.30 | 89.30 | 62.33 | 100.00 | 0.00 | 27.65 | 25.69 | 15.29 | 36 | 0 |
| `astro` | `galaxy_lbvh` | `galaxy_lbvh_morton_init` | 1 | 12.61 | 27.77 | 11.64 | 90.57 | 61.66 | 99.90 | 0.01 | 32.00 | 30.50 | 18.12 | 24 | 0 |
| `astro` | `stars` | `stars_photosphere_trace` | 2 | 72663.54 | 83.32 | 0.00 | 8.06 | 2.16 | 97.53 | 985.84 | 27.46 | 27.21 | 9.91 | 146 | 0 |
| `astro` | `stars` | `stars_pulsar_trace` | 1 | 99215.58 | 83.95 | 0.00 | 12.59 | 3.06 | 97.72 | 1917.98 | 28.83 | 28.15 | 14.66 | 146 | 0 |
| `astro` | `stars` | `stars_supernova_trace` | 3 | 126921.02 | 82.71 | 0.00 | 12.07 | 3.54 | 96.18 | 3820.99 | 27.03 | 26.81 | 19.41 | 124 | 0 |
| `astro` | `stars` | `stars_tde_trace` | 1 | 86568.96 | 81.52 | 0.00 | 7.08 | 0.97 | 98.68 | 1617.28 | 23.91 | 23.39 | 22.23 | 128 | 0 |
| `mc` | `spx100k` | `advance_track_and_tally` | 2 | 209.79 | 70.08 | 25.62 | 68.46 | 60.28 | 86.37 | 35.12 | 29.54 | 26.94 | 54.32 | 62 | 0 |
| `mc` | `spx100k` | `build_collision_flags` | 2 | 7.34 | 8.29 | 37.38 | 86.11 | 84.77 | 0.00 | 0.00 | 31.99 | 27.43 | 79.25 | 16 | 0 |
| `mc` | `spx100k` | `build_round_flags` | 2 | 7.78 | 8.46 | 36.96 | 89.39 | 84.78 | 0.00 | 0.00 | 31.99 | 27.43 | 79.16 | 16 | 0 |
| `mc` | `spx100k` | `collision_ce` | 1 | 241.73 | 64.37 | 15.37 | 64.30 | 58.60 | 92.42 | 21.22 | 16.67 | 15.77 | 42.65 | 56 | 0 |
| `mc` | `spx100k` | `compact_queue` | 3 | 8.48 | 15.53 | 37.05 | 87.35 | 41.22 | 100.00 | 0.00 | 31.99 | 25.22 | 71.78 | 20 | 0 |
| `mc` | `spx100k` | `compact_queue_block_scan` | 4 | 7.06 | 20.98 | 5.18 | 99.47 | 10.88 | 98.57 | 1.53 | 31.52 | 26.85 | 74.08 | 27 | 0 |
| `mc` | `spx100k` | `compact_queue_scan_blocks` | 4 | 10.69 | 0.45 | 0.29 | 100.00 | 20.87 | 98.75 | 0.00 | 31.88 | 18.44 | 16.43 | 40 | 0 |
| `mc` | `spx100k` | `geom_distance_csg` | 2 | 56.00 | 50.11 | 46.59 | 83.66 | 67.59 | 100.00 | 0.00 | 31.99 | 30.39 | 56.98 | 54 | 0 |
| `mc` | `spx100k` | `surface_cross_csg` | 2 | 7.95 | 4.71 | 35.47 | 91.62 | 88.83 | 0.00 | 0.00 | 32.00 | 28.00 | 67.82 | 48 | 0 |
| `mc` | `spx100k` | `xs_lookup` | 2 | 65.58 | 69.22 | 10.13 | 62.69 | 25.58 | 92.86 | 11.71 | 25.18 | 22.95 | 67.68 | 31 | 0 |
| `nuclear` | `cram` | `cram16_batched_ipf_f64` | 1 | 5220.32 | 21.92 | 0.12 | 29.75 | 0.42 | 99.95 | 1.79 | 31.96 | 30.96 | 2.32 | 92 | 0 |
| `nuclear` | `pcg` | `sp3_pcg_init_scalars_tol_f64` | 1 | 10.82 | 0.49 | 1.24 | 94.48 | 32.25 | 97.73 | 0.01 | 28.91 | 27.74 | 12.62 | 40 | 0 |
| `nuclear` | `pcg` | `sp3_pcg_update_p_dev_f64` | 4 | 31.76 | 30.57 | 81.45 | 62.84 | 66.40 | 0.00 | 0.00 | 32.00 | 30.06 | 82.47 | 16 | 0 |
| `nuclear` | `pcg` | `sp3_pcg_xr_precond_dots_beta_f32_f64` | 5 | 103.30 | 60.15 | 65.00 | 42.56 | 52.92 | 98.00 | 3.72 | 31.40 | 27.16 | 93.41 | 40 | 0 |
| `nuclear` | `pin_atg` | `atg_fp64_gemm_batched_ref` | 1 | 1913.09 | 83.44 | 12.76 | 5.33 | 26.61 | 100.00 | 0.00 | 32.00 | 30.18 | 97.00 | 37 | 0 |
| `nuclear` | `pin_atg` | `atg_ozaki_gemm_batched_s8_f64` | 3 | 1316.74 | 87.95 | 14.75 | 0.95 | 21.98 | 100.00 | 0.00 | 32.00 | 30.30 | 93.45 | 37 | 0 |
| `nuclear` | `pin_atg` | `atg_ozaki_gemm_tiled_s8_f64` | 3 | 2611.78 | 51.31 | 6.50 | 40.49 | 20.02 | 94.92 | 114.76 | 30.19 | 28.24 | 14.35 | 210 | 0 |
| `nuclear` | `pin_atg` | `sp3_reconstruct_pins_f64` | 1 | 24.67 | 65.75 | 16.10 | 67.20 | 46.40 | 97.04 | 1.54 | 31.60 | 28.50 | 77.23 | 30 | 0 |
| `nuclear` | `spmv` | `sp3_compact_extract_diag_inv_f32` | 1 | 65.22 | 69.61 | 39.89 | 27.72 | 35.31 | 100.00 | 0.00 | 32.00 | 30.77 | 85.75 | 22 | 0 |
| `nuclear` | `spmv` | `sp3_compact_spmv_dot_alpha_f64` | 1 | 183.39 | 49.96 | 81.69 | 46.53 | 39.49 | 90.44 | 23.34 | 26.94 | 21.59 | 93.79 | 40 | 0 |
| `nuclear` | `spmv` | `sp3_compact_spmv_f64` | 1 | 169.92 | 42.85 | 87.96 | 36.10 | 50.62 | 80.85 | 27.96 | 23.82 | 18.98 | 74.66 | 40 | 0 |
| `nuclear` | `th` | `subchannel_axial_march_block_f64` | 2 | 491955.60 | 78.66 | 0.06 | 8.84 | 9.66 | 93.42 | 57793.34 | 17.02 | 16.02 | 37.12 | 80 | 0 |
| `nuclear` | `th` | `subchannel_pin_tdma_f64` | 2 | 726952.13 | 81.09 | 7.71 | 62.71 | 0.68 | 99.97 | 388.64 | 31.04 | 29.84 | 23.45 | 156 | 0 |

## Highlights

- **Highest L1/TEX miss %:** `galaxy_lbvh_max_depth` (100.0%), `compact_queue_scan_blocks` (100.0%), `compact_queue_block_scan` (99.5%), `galaxy_lbvh_bbox_block` (97.6%), `sp3_pcg_init_scalars_tol_f64` (94.5%)
- **Lowest warp branch efficiency %:** `galaxy_lbvh_aabb_leaf_full` (0.0%, 0.0 div), `galaxy_lbvh_init_leaf_links` (0.0%, 0.0 div), `build_collision_flags` (0.0%, 0.0 div), `build_round_flags` (0.0%, 0.0 div), `surface_cross_csg` (0.0%, 0.0 div)

