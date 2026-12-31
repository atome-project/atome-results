# `atome-astro` GPU Microbenchmark Report

- **GPU:** `NVIDIA L4` (`sm_89`, `23034 MiB` VRAM)

## `ptxas` Register & Spill Audit

| File | Entry | Regs | Stack (B) | Spill S/L |
| :--- | :--- | ---: | ---: | :---: |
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
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_karras_ranges` | 18 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_lbvh_build.cu` | `galaxy_lbvh_morton_codes` | 20 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_nbody.cu` | `galaxy_kick_close` | 30 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_nbody.cu` | `galaxy_kick_drift` | 32 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_nbody.cu` | `galaxy_direct_accel` | 44 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_sph.cu` | `galaxy_kdk_hydro_close` | 28 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_sph.cu` | `galaxy_kdk_hydro_step` | 30 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_sph.cu` | `galaxy_sph_cool_sfr` | 36 | 0 | 0/0 |
| `crates/atome-astro-galaxy/kernels/galaxy_sph.cu` | `galaxy_sph_forces` | 85 | 0 | 0/0 |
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
| `crates/atome-astro-galaxy/kernels/galaxy_volrt.cu` | `galaxy_volrt_deposit` | 74 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_kerr.cu` | `grrt_kerr_grmhd_trace` | 202 | 64 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_kerr.cu` | `grrt_kerr_slowlight_trace` | 246 | 64 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_kerr.cu` | `grrt_kerr_accumulate_chunk` | 36 | 0 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_kerr.cu` | `grrt_kerr_shade_escaped` | 88 | 64 | 0/0 |
| `crates/atome-astro-rt/kernels/grrt_kerr.cu` | `grrt_kerr_step` | 186 | 208 | 0/0 |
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
| `crates/atome-astro-stars/kernels/stars_rt.cu` | `stars_supernova_trace` | 136 | 64 | 0/0 |
| `crates/atome-astro-stars/kernels/stars_rt.cu` | `stars_photosphere_trace` | 146 | 88 | 0/0 |
| `crates/atome-astro-stars/kernels/stars_rt.cu` | `stars_pulsar_trace` | 146 | 64 | 0/0 |
| `crates/atome-astro-stars/kernels/stars_rt.cu` | `stars_tde_trace` | 156 | 64 | 0/0 |

## Track E Stars Kernel-Only Microbench

| Workload | Kernel | Dims | Min (ms) | Median (ms) | P95 (ms) | Thr (mrays/s) | D2H (ms / GB/s) | Est. 18K (s) | Speedup |
| :--- | :--- | :---: | ---: | ---: | ---: | ---: | :---: | ---: | :---: |
| `tde_stream` | `stars_tde_trace` | 1920x1080 | 17693.453 | 17695.769 | 17697.951 | 0.1172 | 34.848 / 1.43 | 1933.63 | — |
| `pulsar_sly4` | `stars_pulsar_trace` | 1920x1080 | 507.270 | 507.316 | 507.416 | 4.0874 | 34.817 / 1.43 | 55.43 | — |
| `star_solar` | `stars_photosphere_trace` | 1920x1080 | 136.279 | 136.298 | 136.372 | 15.2137 | 26.674 / 1.87 | 14.89 | — |
| `star_wolf_rayet` | `stars_photosphere_trace` | 1920x1080 | 790.875 | 791.019 | 795.017 | 2.6214 | 26.225 / 1.90 | 86.44 | — |
| `type_ii_supernova` | `stars_supernova_trace` | 1920x1080 | 743.765 | 743.966 | 744.202 | 2.7872 | 25.689 / 1.94 | 81.29 | — |
| `snia_w7` | `stars_supernova_trace` | 1920x1080 | 1113.055 | 1113.989 | 1115.607 | 1.8614 | 25.902 / 1.92 | 121.73 | — |
| `kilonova_gw170817` | `stars_supernova_trace` | 1920x1080 | 687.058 | 687.547 | 688.225 | 3.0159 | 26.233 / 1.90 | 75.13 | — |

## Track E Stars Kernel-Only Microbench (4K)

| Workload | Kernel | Dims | Min (ms) | Median (ms) | P95 (ms) | Thr (mrays/s) | D2H (ms / GB/s) | Est. 18K (s) | Speedup |
| :--- | :--- | :---: | ---: | ---: | ---: | ---: | :---: | ---: | :---: |
| `tde_stream` | `stars_tde_trace` | 3840x2160 | 70244.678 | 70245.986 | 70249.428 | 0.1181 | 134.888 / 1.48 | 1918.96 | — |
| `pulsar_sly4` | `stars_pulsar_trace` | 3840x2160 | 1985.643 | 1985.692 | 1985.965 | 4.1771 | 135.335 / 1.47 | 54.24 | — |
| `star_solar` | `stars_photosphere_trace` | 3840x2160 | 521.837 | 521.855 | 521.866 | 15.8941 | 137.341 / 1.45 | 14.26 | — |
| `star_wolf_rayet` | `stars_photosphere_trace` | 3840x2160 | 3076.870 | 3076.983 | 3077.182 | 2.6956 | 136.644 / 1.46 | 84.06 | — |
| `type_ii_supernova` | `stars_supernova_trace` | 3840x2160 | 2872.546 | 2872.724 | 2873.034 | 2.8873 | 138.303 / 1.44 | 78.48 | — |
| `snia_w7` | `stars_supernova_trace` | 3840x2160 | 4312.578 | 4312.909 | 4313.207 | 1.9232 | 134.807 / 1.48 | 117.82 | — |
| `kilonova_gw170817` | `stars_supernova_trace` | 3840x2160 | 2654.642 | 2654.827 | 2655.185 | 3.1243 | 135.387 / 1.47 | 72.52 | — |

## Black Hole Suite (`bench_blackhole.csv`)

| Benchmark | Backend | Dims | SPP | Steps | Wall (ms) | Throughput |
| :--- | :---: | :---: | ---: | ---: | ---: | ---: |
| `schwarzschild_grrt` | cpu | 256x144 | 4 | 512 | 237.62 | 0.6206 mrays/s |
| `kerr_grrt` | cpu | 256x144 | 4 | 512 | 833.33 | 0.1769 mrays/s |
| `kerr_slowlight_flare` | cpu | 256x144 | 4 | 512 | 1042.68 | 0.1414 mrays/s |
| `kerr_grmhd_mad` | cpu | 256x144 | 2 | 512 | 753.01 | 0.0979 mrays/s |
| `kerr_pol_230ghz` | cpu | 128x128 | 1 | 512 | 283.67 | 0.0578 mrays/s |
| `postproc_bloom_ppm` | cpu | 1280x720 | 1 | 0 | 68.15 | 13.5231 mpx/s |
| `schwarzschild_grrt` | gpu | 256x144 | 4 | 512 | 54.69 | 2.6961 mrays/s |
| `schwarzschild_grrt_1080p` | gpu | 1920x1080 | 16 | 1024 | 6369.90 | 5.2085 mrays/s |
| `kerr_grrt` | gpu | 256x144 | 4 | 512 | 181.18 | 0.8139 mrays/s |
| `kerr_grrt_1080p` | gpu | 1920x1080 | 16 | 1536 | 30954.07 | 1.0718 mrays/s |
| `kerr_pol_step_kernel` | gpu | 256x256 | 64 | 64 | 6.14 | 683.3620 msteps/s |
| `kerr_slowlight_flare` | gpu | 256x144 | 4 | 512 | 198.75 | 0.7419 mrays/s |
| `kerr_grmhd_mad` | gpu | 256x144 | 2 | 512 | 131.19 | 0.5620 mrays/s |
| `kerr_pol_230ghz` | gpu | 128x128 | 1 | 512 | 55.93 | 0.2929 mrays/s |
| `postproc_bloom_ppm` | gpu | 1280x720 | 1 | 0 | 15.26 | 60.3929 mpx/s |

## Galaxy Suite (`bench_galaxy.csv`)

| Benchmark | Backend | N | Steps | ms/step | Throughput |
| :--- | :---: | ---: | ---: | ---: | ---: |
| `direct_nbody` | cpu | 2048 | 3 | 41.95 | 23.840 steps/s |
| `lbvh_gravity` | cpu | 4096 | 3 | 10.56 | 94.651 steps/s |
| `lbvh_quad_f32_gravity` | cpu | 4096 | 3 | 8.72 | 114.730 steps/s |
| `sph_coupled` | cpu | 2048 | 3 | 6.31 | 158.526 steps/s |
| `karras_build` | cpu | 4096 | 1 | 2.71 | 1511.459 kpart/s |
| `volrt_tiny_320x180` | cpu | 2048 | 1 | 396.08 | 0.145 mrays/s |
| `hubble_splat_720p` | cpu | 4096 | 1 | 781.49 | 1.179 mpx/s |
| `direct_nbody` | gpu | 2048 | 5 | 6.08 | 164.564 steps/s |
| `direct_nbody` | gpu | 16384 | 5 | 97.11 | 10.298 steps/s |
| `lbvh_gravity` | gpu | 4096 | 5 | 5.65 | 177.002 steps/s |
| `lbvh_gravity` | gpu | 16384 | 5 | 13.59 | 73.575 steps/s |
| `lbvh_gravity` | gpu | 65536 | 5 | 45.49 | 21.983 steps/s |
| `lbvh_quad_f32_gravity` | gpu | 4096 | 5 | 7.63 | 131.073 steps/s |
| `lbvh_quad_f32_gravity` | gpu | 16384 | 5 | 18.16 | 55.054 steps/s |
| `lbvh_quad_f32_gravity` | gpu | 65536 | 5 | 56.91 | 17.571 steps/s |
| `sph_coupled` | gpu | 4096 | 3 | 30.34 | 32.961 steps/s |
| `sph_coupled` | gpu | 16384 | 3 | 62.27 | 16.060 steps/s |
| `sph_coupled` | gpu | 65536 | 3 | 144.06 | 6.941 steps/s |
| `volrt_standard_raw_1080p` | gpu | 16384 | 1 | 1377.25 | 1.506 mrays/s |
| `volrt_standard_1080p` | gpu | 16384 | 1 | 1513.68 | 1.370 mrays/s |
| `volrt_high_1080p` | gpu | 16384 | 1 | 1794.77 | 1.155 mrays/s |

