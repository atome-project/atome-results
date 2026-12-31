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
| `tde_stream` | `stars_tde_trace` | 1920x1080 | 17691.695 | 17696.060 | 17698.212 | 0.1172 | 18.816 / 2.64 | 1933.66 | — |
| `pulsar_sly4` | `stars_pulsar_trace` | 1920x1080 | 506.587 | 506.679 | 506.737 | 4.0925 | 17.419 / 2.86 | 55.37 | — |
| `star_solar` | `stars_photosphere_trace` | 1920x1080 | 136.115 | 136.157 | 136.217 | 15.2295 | 10.375 / 4.80 | 14.88 | — |
| `star_wolf_rayet` | `stars_photosphere_trace` | 1920x1080 | 789.600 | 790.005 | 794.013 | 2.6248 | 10.397 / 4.79 | 86.32 | — |
| `type_ii_supernova` | `stars_supernova_trace` | 1920x1080 | 742.583 | 742.898 | 743.079 | 2.7912 | 10.603 / 4.69 | 81.18 | — |
| `snia_w7` | `stars_supernova_trace` | 1920x1080 | 1111.699 | 1113.045 | 1114.261 | 1.8630 | 10.972 / 4.54 | 121.62 | — |
| `kilonova_gw170817` | `stars_supernova_trace` | 1920x1080 | 686.120 | 687.036 | 687.445 | 3.0182 | 10.192 / 4.88 | 75.07 | — |

## Black Hole Suite (`bench_blackhole.csv`)

| Benchmark | Backend | Dims | SPP | Steps | Wall (ms) | Throughput |
| :--- | :---: | :---: | ---: | ---: | ---: | ---: |
| `schwarzschild_grrt` | cpu | 256x144 | 4 | 512 | 243.95 | 0.6045 mrays/s |
| `kerr_grrt` | cpu | 256x144 | 4 | 512 | 826.90 | 0.1783 mrays/s |
| `kerr_slowlight_flare` | cpu | 256x144 | 4 | 512 | 1057.53 | 0.1394 mrays/s |
| `kerr_grmhd_mad` | cpu | 256x144 | 2 | 512 | 814.37 | 0.0905 mrays/s |
| `kerr_pol_230ghz` | cpu | 128x128 | 1 | 512 | 309.67 | 0.0529 mrays/s |
| `postproc_bloom_ppm` | cpu | 1280x720 | 1 | 0 | 88.92 | 10.3646 mpx/s |
| `schwarzschild_grrt` | gpu | 256x144 | 4 | 512 | 55.15 | 2.6737 mrays/s |
| `schwarzschild_grrt_1080p` | gpu | 1920x1080 | 16 | 1024 | 6371.80 | 5.2069 mrays/s |
| `kerr_grrt` | gpu | 256x144 | 4 | 512 | 180.85 | 0.8153 mrays/s |
| `kerr_grrt_1080p` | gpu | 1920x1080 | 16 | 1536 | 30947.97 | 1.0720 mrays/s |
| `kerr_pol_step_kernel` | gpu | 256x256 | 64 | 64 | 6.20 | 676.9474 msteps/s |
| `kerr_slowlight_flare` | gpu | 256x144 | 4 | 512 | 198.82 | 0.7417 mrays/s |
| `kerr_grmhd_mad` | gpu | 256x144 | 2 | 512 | 130.26 | 0.5660 mrays/s |
| `kerr_pol_230ghz` | gpu | 128x128 | 1 | 512 | 55.98 | 0.2927 mrays/s |
| `postproc_bloom_ppm` | gpu | 1280x720 | 1 | 0 | 12.81 | 71.9372 mpx/s |

## Galaxy Suite (`bench_galaxy.csv`)

| Benchmark | Backend | N | Steps | ms/step | Throughput |
| :--- | :---: | ---: | ---: | ---: | ---: |
| `direct_nbody` | cpu | 2048 | 3 | 43.20 | 23.150 steps/s |
| `lbvh_gravity` | cpu | 4096 | 3 | 11.82 | 84.574 steps/s |
| `lbvh_quad_f32_gravity` | cpu | 4096 | 3 | 9.12 | 109.714 steps/s |
| `sph_coupled` | cpu | 2048 | 3 | 7.29 | 137.218 steps/s |
| `karras_build` | cpu | 4096 | 1 | 2.66 | 1537.253 kpart/s |
| `volrt_tiny_320x180` | cpu | 2048 | 1 | 436.45 | 0.132 mrays/s |
| `hubble_splat_720p` | cpu | 4096 | 1 | 816.23 | 1.129 mpx/s |
| `direct_nbody` | gpu | 2048 | 5 | 6.08 | 164.483 steps/s |
| `direct_nbody` | gpu | 16384 | 5 | 97.12 | 10.296 steps/s |
| `lbvh_gravity` | gpu | 4096 | 5 | 5.65 | 176.857 steps/s |
| `lbvh_gravity` | gpu | 16384 | 5 | 13.59 | 73.607 steps/s |
| `lbvh_gravity` | gpu | 65536 | 5 | 45.97 | 21.752 steps/s |
| `lbvh_quad_f32_gravity` | gpu | 4096 | 5 | 7.71 | 129.779 steps/s |
| `lbvh_quad_f32_gravity` | gpu | 16384 | 5 | 18.18 | 54.991 steps/s |
| `lbvh_quad_f32_gravity` | gpu | 65536 | 5 | 56.87 | 17.583 steps/s |
| `sph_coupled` | gpu | 4096 | 3 | 30.40 | 32.890 steps/s |
| `sph_coupled` | gpu | 16384 | 3 | 62.36 | 16.036 steps/s |
| `sph_coupled` | gpu | 65536 | 3 | 144.91 | 6.901 steps/s |
| `volrt_standard_raw_1080p` | gpu | 16384 | 1 | 1367.15 | 1.517 mrays/s |
| `volrt_standard_1080p` | gpu | 16384 | 1 | 1518.75 | 1.365 mrays/s |
| `volrt_high_1080p` | gpu | 16384 | 1 | 1797.24 | 1.154 mrays/s |

