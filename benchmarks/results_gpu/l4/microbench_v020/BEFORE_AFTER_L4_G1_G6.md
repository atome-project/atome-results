# Before-vs-After GPU Comparison (vs `l4/microbench_v020`)

## 1. Timing & Throughput Deltas

| Layer | Kernel | Scale | Base ms | New ms | Speedup | Base Tput | New Tput | Unit |
| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| `astro` | `direct_nbody` | `n=16384` | 97.121 | 97.215 | **1.00x** | 10.2964 | 10.2865 | steps/s |
| `astro` | `direct_nbody` | `n=2048` | 6.080 | 6.083 | **1.00x** | 164.4831 | 164.3984 | steps/s |
| `astro` | `hubble_splat_720p` | `n=4096` | 816.232 | 754.362 | **1.08x** | 1.1291 | 1.2217 | mpx/s |
| `astro` | `karras_build` | `n=4096` | 2.664 | 1.022 | **2.61x** | 1537.2525 | 4008.5103 | kpart/s |
| `astro` | `kerr_grmhd_mad` | `256x144` | 130.261 | 131.296 | **0.99x** | 0.5660 | 0.5615 | mrays/s |
| `astro` | `kerr_grrt` | `256x144` | 180.850 | 180.796 | **1.00x** | 0.8153 | 0.8156 | mrays/s |
| `astro` | `kerr_grrt_1080p` | `1920x1080` | 30947.965 | 29661.789 | **1.04x** | 1.0720 | 1.1185 | mrays/s |
| `astro` | `kerr_pol_230ghz` | `128x128` | 55.976 | 55.948 | **1.00x** | 0.2927 | 0.2928 | mrays/s |
| `astro` | `kerr_pol_step_kernel` | `256x256` | 6.196 | 6.134 | **1.01x** | 676.9474 | 683.7906 | msteps/s |
| `astro` | `kerr_slowlight_flare` | `256x144` | 198.816 | 198.848 | **1.00x** | 0.7417 | 0.7416 | mrays/s |
| `astro` | `kilonova_gw170817` | `1920x1080` | 687.036 | 544.384 | **1.26x** | 3.0182 | 3.8091 | mrays/s |
| `astro` | `lbvh_gravity` | `n=16384` | 13.586 | 8.131 | **1.67x** | 73.6070 | 122.9833 | steps/s |
| `astro` | `lbvh_gravity` | `n=4096` | 5.654 | 5.286 | **1.07x** | 176.8572 | 189.1711 | steps/s |
| `astro` | `lbvh_gravity` | `n=65536` | 45.973 | 34.356 | **1.34x** | 21.7519 | 29.1070 | steps/s |
| `astro` | `lbvh_quad_f32_gravity` | `n=16384` | 18.185 | 11.022 | **1.65x** | 54.9910 | 90.7277 | steps/s |
| `astro` | `lbvh_quad_f32_gravity` | `n=4096` | 7.705 | 7.043 | **1.09x** | 129.7793 | 141.9774 | steps/s |
| `astro` | `lbvh_quad_f32_gravity` | `n=65536` | 56.874 | 47.052 | **1.21x** | 17.5828 | 21.2529 | steps/s |
| `astro` | `postproc_bloom_ppm` | `1280x720` | 12.811 | 15.332 | **0.84x** | 71.9372 | 60.1095 | mpx/s |
| `astro` | `pulsar_sly4` | `1920x1080` | 506.679 | 506.649 | **1.00x** | 4.0925 | 4.0928 | mrays/s |
| `astro` | `schwarzschild_grrt` | `256x144` | 55.150 | 54.573 | **1.01x** | 2.6737 | 2.7020 | mrays/s |
| `astro` | `schwarzschild_grrt_1080p` | `1920x1080` | 6371.795 | 6372.025 | **1.00x** | 5.2069 | 5.2068 | mrays/s |
| `astro` | `snia_w7` | `1920x1080` | 1113.045 | 862.768 | **1.29x** | 1.8630 | 2.4034 | mrays/s |
| `astro` | `sph_coupled` | `n=16384` | 62.360 | 55.787 | **1.12x** | 16.0358 | 17.9253 | steps/s |
| `astro` | `sph_coupled` | `n=2048` | 7.288 | 4.442 | **1.64x** | 137.2176 | 225.1172 | steps/s |
| `astro` | `sph_coupled` | `n=4096` | 30.404 | 29.220 | **1.04x** | 32.8903 | 34.2229 | steps/s |
| `astro` | `sph_coupled` | `n=65536` | 144.908 | 136.740 | **1.06x** | 6.9009 | 7.3132 | steps/s |
| `astro` | `star_solar` | `1920x1080` | 136.157 | 115.412 | **1.18x** | 15.2295 | 17.9669 | mrays/s |
| `astro` | `star_wolf_rayet` | `1920x1080` | 790.005 | 603.001 | **1.31x** | 2.6248 | 3.4388 | mrays/s |
| `astro` | `tde_stream` | `1920x1080` | 17696.060 | 386.942 | **45.73x** | 0.1172 | 5.3589 | mrays/s |
| `astro` | `type_ii_supernova` | `1920x1080` | 742.898 | 597.646 | **1.24x** | 2.7912 | 3.4696 | mrays/s |
| `astro` | `volrt_high_1080p` | `n=16384` | 1797.243 | 1797.000 | **1.00x** | 1.1538 | 1.1539 | mrays/s |
| `astro` | `volrt_standard_1080p` | `n=16384` | 1518.746 | 1517.184 | **1.00x** | 1.3653 | 1.3667 | mrays/s |
| `astro` | `volrt_standard_raw_1080p` | `n=16384` | 1367.154 | 1373.474 | **1.00x** | 1.5167 | 1.5097 | mrays/s |
| `astro` | `volrt_tiny_320x180` | `n=2048` | 436.455 | 400.467 | **1.09x** | 0.1320 | 0.1438 | mrays/s |
| `mc` | `spx-cmp-het_auto` | `n=10000` | _new_ | 421.11 | **new** | — | 142481.0 | p/s |
| `mc` | `spx-cmp-het_auto` | `n=100000` | _new_ | 600.02 | **new** | — | 999959.5 | p/s |
| `mc` | `spx-cmp-het_auto` | `n=1000000` | _new_ | 2387.83 | **new** | — | 2512740.9 | p/s |
| `mc` | `spx-cmp-het_energy` | `n=10000` | 670.09 | 676.28 | **0.99x** | 89540.1 | 88720.7 | p/s |
| `mc` | `spx-cmp-het_energy` | `n=100000` | 1136.71 | 1141.86 | **1.00x** | 527840.5 | 525457.4 | p/s |
| `mc` | `spx-cmp-het_energy` | `n=1000000` | 5324.24 | 4886.03 | **1.09x** | 1126921.3 | 1227989.7 | p/s |
| `mc` | `spx-cmp-het_stable` | `n=10000` | 435.02 | 419.63 | **1.04x** | 137923.7 | 142984.2 | p/s |
| `mc` | `spx-cmp-het_stable` | `n=100000` | 603.24 | 592.26 | **1.02x** | 994635.1 | 1013063.4 | p/s |
| `mc` | `spx-cmp-het_stable` | `n=1000000` | 2585.89 | 2386.01 | **1.08x** | 2320279.4 | 2514656.8 | p/s |
| `nuclear` | `cram16` | `2048z_16n` | 2.569216 | 2.132480 | **1.20x** | 3.7752 | 4.5484 | GB/s |
| `nuclear` | `pcg_1g` | `220560cells_g0` | 6.282224 | 6.698496 | **0.94x** | 570.9245 | 535.4449 | GB/s |
| `nuclear` | `pcie_d2h` | `111.1MiB` | 25.095664 | 24.894896 | **1.01x** | 4.6405 | 4.6779 | GB/s |
| `nuclear` | `pcie_h2d` | `111.1MiB` | 25.098495 | 24.270513 | **1.03x** | 4.6399 | 4.7982 | GB/s |
| `nuclear` | `pin_recon` | `117493pins` | 0.012288 | 0.012288 | **1.00x** | 153.8835 | 153.8835 | GB/s |
| `nuclear` | `scatter_33g` | `220560x33G` | 0.776192 | 0.774144 | **1.00x** | 300.0693 | 300.8631 | GB/s |
| `nuclear` | `spmv_bsr` | `220560cells` | 0.050128 | 0.043008 | **1.17x** | 749.0377 | 873.0414 | GB/s |
| `nuclear` | `spmv_dot` | `220560cells` | 0.057344 | 0.058368 | **0.98x** | 716.3212 | 703.7542 | GB/s |
| `nuclear` | `spx33g_sp3` | `220560x33G` | 2721.023338 | 2673.847606 | **1.02x** | 0.4281 | 0.4356 | GB/s |
| `nuclear` | `th_mox_fluid` | `358SAx40L` | 343.979523 | 340.721146 | **1.01x** | 0.4543 | 0.4586 | GB/s |
| `nuclear` | `th_mox_tdma` | `97018pins` | 501.627396 | 491.304947 | **1.02x** | 0.4344 | 0.4435 | GB/s |
| `nuclear` | `th_rb_fluid` | `225SAx40L` | 42.149952 | 42.866688 | **0.98x** | 0.7926 | 0.7793 | GB/s |
| `nuclear` | `th_rb_tdma` | `20475pins` | 76.923393 | 75.265022 | **1.02x** | 0.6009 | 0.6141 | GB/s |

## 2. `ptxas` Register, SMEM & Spill Deltas (Changed Entries)

| File | Entry | Regs (B→N) | SMEM B (B→N) | Stack B (B→N) | Spill S/L (B→N) |
| :--- | :--- | :---: | :---: | :---: | :---: |
| `atg_int8_kernels.cu` | `atg_ozaki_gemm_tiled_s8_f64` | 60→210 | 18432→18432 | 256→0 | 0/0→0/0 |
| `cmfd_resident.cu` | `cmfd_collapse_cells_1g_gm_f64` | new:44 | new:0 | new:0 | new:0/0 |
| `cmfd_resident.cu` | `cmfd_fission_gm_f64` | new:40 | new:0 | new:0 | new:0/0 |
| `cmfd_resident.cu` | `cmfd_restrict_faces_gm_f64` | new:64 | new:0 | new:0 | new:0/0 |
| `cmfd_resident.cu` | `cmfd_transpose_cg_to_gc_f64` | new:28 | new:0 | new:0 | new:0/0 |
| `cmfd_resident.cu` | `coarse_bicgstab_1block_f64` | 80→128 | 6184→6240 | 72→0 | 72/144→0/0 |
| `collision.cu` | `build_collision_flags` | new:10 | new:0 | new:0 | new:0/0 |
| `cram16_batched.cu` | `cram16_batched_ipf_f64` | 72→92 | 0→0 | 40→8 | 56/288→0/0 |
| `cram16_batched.cu` | `cram16_batched_ipf_warp_f64` | new:72 | new:18944 | new:8 | new:0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_karras_ranges` | 18→16 | 0→0 | 0→0 | 0/0→0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_merge_h_upper` | new:16 | new:1060 | new:0 | new:0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_merge_upper` | new:36 | new:1060 | new:0 | new:0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_quad_merge_upper_f32` | new:44 | new:1060 | new:0 | new:0/0 |
| `galaxy_sph.cu` | `galaxy_sph_forces` | 85→90 | 0→0 | 0→0 | 0/0→0/0 |
| `galaxy_volrt.cu` | `galaxy_volrt_deposit` | 74→76 | 0→0 | 0→0 | 0/0→0/0 |
| `grrt_kerr.cu` | `grrt_kerr_step` | 186→216 | 0→96 | 208→112 | 0/0→0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_pcg_init_res_precond_f32_f64` | 48→40 | 6144→6144 | 0→0 | 0/0→0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_pcg_init_res_precond_f64_f64` | 48→40 | 6144→6144 | 0→0 | 0/0→0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_pcg_init_res_precond_lanes_f32_f64` | 64→62 | 6144→6144 | 0→0 | 0/0→0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_spmv_dot_alpha_lanes_f64` | 48→44 | 2052→2052 | 0→0 | 0/0→0/0 |
| `stars_rt.cu` | `stars_photosphere_trace` | 146→146 | 0→3840 | 88→88 | 0/0→0/0 |
| `stars_rt.cu` | `stars_supernova_trace` | 136→124 | 0→2592 | 64→64 | 0/0→0/0 |
| `stars_rt.cu` | `stars_tde_trace` | 156→128 | 0→3504 | 64→64 | 0/0→0/0 |
| `subchannel_th.cu` | `subchannel_axial_march_block_f64` | 48→80 | 8240→8240 | 48→0 | 48/48→0/0 |
| `subchannel_th.cu` | `subchannel_axial_march_scaled_block_f64` | 64→80 | 8240→8240 | 0→0 | 0/0→0/0 |
| `subchannel_th.cu` | `subchannel_pin_tdma_f64` | 128→155 | 0→2048 | 2304→3296 | 0/0→0/0 |
| `subchannel_th.cu` | `subchannel_pin_tdma_scaled_f64` | 128→157 | 0→2048 | 2304→3296 | 0/0→0/0 |

## 3. NCU Cache, Branch & Occupancy Deltas

| Layer | Kernel | Dur us (B→N) | L1 Hit % (B→N) | L2 Hit % (B→N) | Branch Eff % (B→N) | Occ % (B→N) | Regs (B→N) |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `astro` | `galaxy_lbvh_karras_ranges` | 24.19→24.90 | 91.82→86.88 | 66.02→64.77 | 82.94→82.94 | 12.01→11.96 | 18→16 |
| `astro` | `galaxy_lbvh_merge_depth` | 15.07→13.46 | 45.07→10.71 | 36.01→37.67 | 100.00→100.00 | 13.47→15.29 | 36→36 |
| `astro` | `grrt_kerr_step` | 10419.25→10347.31 | 98.39→96.67 | 95.30→94.36 | 97.14→96.91 | 6.43→6.43 | 186→216 |
| `astro` | `stars_photosphere_trace` | 94966.38→72663.54 | 92.21→91.94 | 96.77→97.84 | 97.55→97.53 | 11.04→9.91 | 146→146 |
| `astro` | `stars_pulsar_trace` | 99280.48→99215.58 | 87.40→87.41 | 96.81→96.94 | 97.72→97.72 | 14.66→14.66 | 146→146 |
| `astro` | `stars_supernova_trace` | 157635.46→126921.02 | 92.03→87.93 | 94.00→96.46 | 96.18→96.18 | 13.73→19.41 | 136→124 |
| `astro` | `stars_tde_trace` | 3346213.54→86568.96 | 99.98→92.92 | 98.38→99.03 | 99.96→98.68 | 16.08→22.23 | 156→128 |
| `mc` | `advance_track_and_tally` | 221.95→209.79 | 24.71→31.54 | 38.16→39.72 | 91.33→86.37 | 55.42→54.32 | 62→62 |
| `mc` | `build_round_flags` | 7.65→7.78 | 7.42→10.61 | 15.02→15.22 | 0.00→0.00 | 76.90→79.16 | 16→16 |
| `mc` | `collision_ce` | 398.78→241.73 | 39.47→35.70 | 40.99→41.40 | 93.00→92.42 | 52.05→42.65 | 56→56 |
| `mc` | `compact_queue` | 8.54→8.48 | 5.39→12.65 | 58.29→58.78 | 100.00→100.00 | 72.74→71.78 | 20→20 |
| `mc` | `compact_queue_block_scan` | 7.17→7.06 | 0.56→0.54 | 88.91→89.12 | 98.57→98.57 | 69.90→74.08 | 27→27 |
| `mc` | `compact_queue_scan_blocks` | 10.62→10.69 | 0.00→0.00 | 75.93→79.13 | 98.75→98.75 | 16.24→16.43 | 40→40 |
| `mc` | `geom_distance_csg` | 57.70→56.00 | 4.54→16.34 | 28.90→32.41 | 100.00→100.00 | 57.15→56.98 | 54→54 |
| `mc` | `surface_cross_csg` | 7.94→7.95 | 0.00→8.38 | 9.83→11.18 | 0.00→0.00 | 67.75→67.82 | 48→48 |
| `mc` | `xs_lookup` | 69.89→65.58 | 15.39→37.31 | 73.81→74.42 | 100.00→92.86 | 71.03→67.68 | 31→31 |
| `nuclear` | `atg_fp64_gemm_batched_ref` | 1912.93→1913.09 | 94.67→94.67 | 73.39→73.39 | 100.00→100.00 | 97.03→97.00 | 37→37 |
| `nuclear` | `atg_ozaki_gemm_batched_s8_f64` | 1316.58→1316.74 | 99.06→99.05 | 78.17→78.02 | 100.00→100.00 | 93.32→93.45 | 37→37 |
| `nuclear` | `atg_ozaki_gemm_tiled_s8_f64` | 4206.66→2611.78 | 27.94→59.51 | 99.10→79.98 | 99.51→94.92 | 78.11→14.35 | 48→210 |
| `nuclear` | `cram16_batched_ipf_f64` | 6391.65→5220.32 | 48.68→70.25 | 99.66→99.58 | 99.95→99.95 | 8.30→2.32 | 80→92 |
| `nuclear` | `sp3_compact_extract_diag_inv_f32` | 65.31→65.22 | 72.29→72.28 | 64.21→64.69 | 100.00→100.00 | 85.40→85.75 | 22→22 |
| `nuclear` | `sp3_compact_spmv_dot_alpha_f64` | 183.10→183.39 | 52.39→53.47 | 62.41→60.51 | 75.67→90.44 | 93.85→93.79 | 40→40 |
| `nuclear` | `sp3_compact_spmv_f64` | 173.57→169.92 | 54.71→63.90 | 60.07→49.38 | 60.83→80.85 | 89.01→74.66 | 40→40 |
| `nuclear` | `sp3_pcg_init_scalars_tol_f64` | 10.43→10.82 | 5.52→5.52 | 55.26→67.75 | 97.73→97.73 | 12.45→12.62 | 40→40 |
| `nuclear` | `sp3_pcg_update_p_dev_f64` | 31.78→31.76 | 37.42→37.16 | 33.60→33.60 | 0.00→0.00 | 82.35→82.47 | 16→16 |
| `nuclear` | `sp3_pcg_xr_precond_dots_beta_f32_f64` | 101.44→103.30 | 57.55→57.44 | 46.95→47.08 | 98.00→98.00 | 93.28→93.41 | 40→40 |
| `nuclear` | `sp3_reconstruct_pins_f64` | 24.32→24.67 | 32.65→32.80 | 54.16→53.60 | 97.04→97.04 | 77.37→77.23 | 30→30 |
| `nuclear` | `subchannel_axial_march_block_f64` | 485700.11→491955.60 | 83.03→91.16 | 97.91→90.34 | 93.43→93.42 | 46.62→37.12 | 64→80 |
| `nuclear` | `subchannel_pin_tdma_f64` | 731270.66→726952.13 | 41.09→37.29 | 97.60→99.32 | 99.97→99.97 | 27.18→23.45 | 128→156 |

