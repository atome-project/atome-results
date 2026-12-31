# `atome-astro` GPU Microbenchmark Report

- **GPU:** `NVIDIA L4` (`sm_89`, `23034 MiB` VRAM)

## `ptxas` Register & Spill Audit

| File | Entry | Regs | Stack (B) | Spill S/L |
| :--- | :--- | ---: | ---: | :---: |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_quad_merge_upper_f32` | 44 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_merge_h_upper` | 16 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_merge_upper` | 36 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_quad_merge_depth_f32` | 40 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_quad_leaf_f32` | 32 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_gas_flags` | 16 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_merge_h_depth` | 14 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_h_leaf` | 14 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_merge_depth` | 36 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_aabb_leaf_full` | 36 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_max_depth` | 11 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_compute_depths` | 10 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_compute_skip` | 11 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_init_parents` | 20 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_init_leaf_links` | 10 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_radix_scatter` | 30 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_radix_add_offsets` | 10 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_radix_scan_top` | 22 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_radix_scan_tile` | 21 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_radix_hist` | 40 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_morton_init` | 24 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_bbox_finalize` | 72 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_bbox_block` | 30 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_aabb_merge` | 48 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_aabb_leaf` | 32 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_karras_ranges` | 16 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_morton_codes` | 20 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_nbody.cu` | `galaxy_kick_close` | 30 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_nbody.cu` | `galaxy_kick_drift` | 32 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_nbody.cu` | `galaxy_direct_accel` | 44 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_sph.cu` | `galaxy_kdk_hydro_close` | 28 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_sph.cu` | `galaxy_kdk_hydro_step` | 30 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_sph.cu` | `galaxy_sph_cool_sfr` | 36 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_sph.cu` | `galaxy_sph_forces` | 90 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_sph.cu` | `galaxy_sph_density_h` | 80 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_tree.cu` | `galaxy_tree_accel_quad_f32` | 53 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_tree.cu` | `galaxy_tree_accel` | 48 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_volrt.cu` | `galaxy_volrt_agn_pass` | 128 | 40 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_volrt.cu` | `galaxy_volrt_star_attenuate` | 92 | 40 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_volrt.cu` | `galaxy_volrt_composite_sky_f32` | 120 | 40 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_volrt.cu` | `galaxy_volrt_occ_mask` | 24 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_volrt.cu` | `galaxy_volrt_render_nested` | 128 | 40 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_volrt.cu` | `galaxy_volrt_track` | 96 | 40 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_volrt.cu` | `galaxy_volrt_majorant` | 40 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_volrt.cu` | `galaxy_volrt_deposit` | 76 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_kerr.cu` | `grrt_kerr_grmhd_trace` | 202 | 64 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_kerr.cu` | `grrt_kerr_slowlight_trace` | 246 | 64 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_kerr.cu` | `grrt_kerr_accumulate_chunk` | 36 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_kerr.cu` | `grrt_kerr_shade_escaped` | 88 | 64 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_kerr.cu` | `grrt_kerr_step` | 216 | 112 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_kerr.cu` | `grrt_kerr_init_rays` | 52 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_kerr_pol.cu` | `grrt_kerr_pol_trace` | 176 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_kerr_pol.cu` | `grrt_kerr_pol_transport` | 88 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_kerr_pol.cu` | `grrt_kerr_pol_step` | 78 | 40 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_woodcock.cu` | `grrt_accumulate_chunk` | 36 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_woodcock.cu` | `grrt_woodcock_step` | 206 | 64 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_woodcock.cu` | `grrt_init_rays` | 40 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/postproc_bloom.cu` | `postproc_tonemap_u8` | 40 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/postproc_bloom.cu` | `postproc_accum_up` | 40 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/postproc_bloom.cu` | `postproc_blur_v` | 38 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/postproc_bloom.cu` | `postproc_blur_h` | 39 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/postproc_bloom.cu` | `postproc_down2` | 24 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/postproc_bloom.cu` | `postproc_bright_down2` | 26 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/postproc_bloom.cu` | `postproc_regrade_hdr` | 44 | 0 | 0/0 |
| `crates/atome-astro-stars/kernels/stars_rt.cu` | `stars_supernova_trace` | 124 | 64 | 0/0 |
| `crates/atome-astro-stars/kernels/stars_rt.cu` | `stars_photosphere_trace` | 146 | 88 | 0/0 |
| `crates/atome-astro-stars/kernels/stars_rt.cu` | `stars_pulsar_trace` | 146 | 64 | 0/0 |
| `crates/atome-astro-stars/kernels/stars_rt.cu` | `stars_tde_trace` | 128 | 64 | 0/0 |

## Track E Stars Kernel-Only Microbench

| Workload | Kernel | Dims | Min (ms) | Median (ms) | P95 (ms) | Thr (mrays/s) | D2H (ms / GB/s) | Est. 18K (s) | Speedup |
| :--- | :--- | :---: | ---: | ---: | ---: | ---: | :---: | ---: | :---: |
| `tde_stream` | `stars_tde_trace` | 1920x1080 | 386.729 | 386.942 | 387.442 | 5.3589 | 36.005 / 1.38 | 42.28 | — |
| `pulsar_sly4` | `stars_pulsar_trace` | 1920x1080 | 506.619 | 506.649 | 506.693 | 4.0928 | 35.911 / 1.39 | 55.36 | — |
| `star_solar` | `stars_photosphere_trace` | 1920x1080 | 115.399 | 115.412 | 115.441 | 17.9669 | 26.988 / 1.84 | 12.61 | — |
| `star_wolf_rayet` | `stars_photosphere_trace` | 1920x1080 | 602.982 | 603.001 | 603.012 | 3.4388 | 26.762 / 1.86 | 65.89 | — |
| `type_ii_supernova` | `stars_supernova_trace` | 1920x1080 | 596.489 | 597.646 | 598.548 | 3.4696 | 26.794 / 1.86 | 65.31 | — |
| `snia_w7` | `stars_supernova_trace` | 1920x1080 | 861.628 | 862.768 | 863.670 | 2.4034 | 26.630 / 1.87 | 94.28 | — |
| `kilonova_gw170817` | `stars_supernova_trace` | 1920x1080 | 543.224 | 544.384 | 545.627 | 3.8091 | 27.402 / 1.82 | 59.49 | — |

## Black Hole Suite (`bench_blackhole.csv`)

| Benchmark | Backend | Dims | SPP | Steps | Wall (ms) | Throughput |
| :--- | :---: | :---: | ---: | ---: | ---: | ---: |
| `schwarzschild_grrt` | cpu | 256x144 | 4 | 512 | 241.01 | 0.6118 mrays/s |
| `kerr_grrt` | cpu | 256x144 | 4 | 512 | 520.28 | 0.2834 mrays/s |
| `kerr_slowlight_flare` | cpu | 256x144 | 4 | 512 | 1045.61 | 0.1410 mrays/s |
| `kerr_grmhd_mad` | cpu | 256x144 | 2 | 512 | 790.06 | 0.0933 mrays/s |
| `kerr_pol_230ghz` | cpu | 128x128 | 1 | 512 | 285.09 | 0.0575 mrays/s |
| `postproc_bloom_ppm` | cpu | 1280x720 | 1 | 0 | 68.40 | 13.4731 mpx/s |
| `schwarzschild_grrt` | gpu | 256x144 | 4 | 512 | 54.57 | 2.7020 mrays/s |
| `schwarzschild_grrt_1080p` | gpu | 1920x1080 | 16 | 1024 | 6372.02 | 5.2068 mrays/s |
| `kerr_grrt` | gpu | 256x144 | 4 | 512 | 180.80 | 0.8156 mrays/s |
| `kerr_grrt_1080p` | gpu | 1920x1080 | 16 | 1536 | 29661.79 | 1.1185 mrays/s |
| `kerr_pol_step_kernel` | gpu | 256x256 | 64 | 64 | 6.13 | 683.7906 msteps/s |
| `kerr_slowlight_flare` | gpu | 256x144 | 4 | 512 | 198.85 | 0.7416 mrays/s |
| `kerr_grmhd_mad` | gpu | 256x144 | 2 | 512 | 131.30 | 0.5615 mrays/s |
| `kerr_pol_230ghz` | gpu | 128x128 | 1 | 512 | 55.95 | 0.2928 mrays/s |
| `postproc_bloom_ppm` | gpu | 1280x720 | 1 | 0 | 15.33 | 60.1095 mpx/s |

## Galaxy Suite (`bench_galaxy.csv`)

| Benchmark | Backend | N | Steps | ms/step | Throughput |
| :--- | :---: | ---: | ---: | ---: | ---: |
| `direct_nbody` | cpu | 2048 | 3 | 41.86 | 23.889 steps/s |
| `lbvh_gravity` | cpu | 4096 | 3 | 5.42 | 184.595 steps/s |
| `lbvh_quad_f32_gravity` | cpu | 4096 | 3 | 8.77 | 114.035 steps/s |
| `sph_coupled` | cpu | 2048 | 3 | 4.44 | 225.117 steps/s |
| `karras_build` | cpu | 4096 | 1 | 1.02 | 4008.510 kpart/s |
| `volrt_tiny_320x180` | cpu | 2048 | 1 | 400.47 | 0.144 mrays/s |
| `hubble_splat_720p` | cpu | 4096 | 1 | 754.36 | 1.222 mpx/s |
| `direct_nbody` | gpu | 2048 | 5 | 6.08 | 164.398 steps/s |
| `direct_nbody` | gpu | 16384 | 5 | 97.22 | 10.287 steps/s |
| `lbvh_gravity` | gpu | 4096 | 5 | 5.29 | 189.171 steps/s |
| `lbvh_gravity` | gpu | 16384 | 5 | 8.13 | 122.983 steps/s |
| `lbvh_gravity` | gpu | 65536 | 5 | 34.36 | 29.107 steps/s |
| `lbvh_quad_f32_gravity` | gpu | 4096 | 5 | 7.04 | 141.977 steps/s |
| `lbvh_quad_f32_gravity` | gpu | 16384 | 5 | 11.02 | 90.728 steps/s |
| `lbvh_quad_f32_gravity` | gpu | 65536 | 5 | 47.05 | 21.253 steps/s |
| `sph_coupled` | gpu | 4096 | 3 | 29.22 | 34.223 steps/s |
| `sph_coupled` | gpu | 16384 | 3 | 55.79 | 17.925 steps/s |
| `sph_coupled` | gpu | 65536 | 3 | 136.74 | 7.313 steps/s |
| `volrt_standard_raw_1080p` | gpu | 16384 | 1 | 1373.47 | 1.510 mrays/s |
| `volrt_standard_1080p` | gpu | 16384 | 1 | 1517.18 | 1.367 mrays/s |
| `volrt_high_1080p` | gpu | 16384 | 1 | 1797.00 | 1.154 mrays/s |

