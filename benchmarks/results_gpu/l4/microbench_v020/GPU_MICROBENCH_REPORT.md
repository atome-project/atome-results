# Atome Ecosystem — Full GPU Microbenchmark Report

- **GPU:** `NVIDIA L4` (`sm_89`, `23034 MiB` VRAM, driver `580.82.07`)
- **Clocks / Power:** `2040 MHz, 6251 MHz` | `72.00 W`
- **CPU Baseline:** `/Users/ugo/Info_projet_perso/atome-project/atome-results/benchmarks/results_cpu/apple_m2/cpu_microbench_master.csv`

## 1. `ptxas` All-Kernel Register & Spill Audit

| File | Entry | Regs | SMEM (B) | Stack (B) | Spill S/L |
| :--- | :--- | ---: | ---: | ---: | :---: |
| `atg_int8_kernels.cu` | `atg_fp64_gemm_batched_ref` | 37 | 0 | 0 | 0/0 |
| `atg_int8_kernels.cu` | `atg_ozaki_gemm_tiled_s8_f64` | 60 | 18432 | 256 | 0/0 |
| `atg_int8_kernels.cu` | `atg_ozaki_gemm_batched_s8_f64` | 37 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicg_xr_rho_f64` | 40 | 6148 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicg_spmv_ts_f64` | 40 | 6148 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicg_s_z_f64` | 42 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicg_spmv_rv_f64` | 40 | 6148 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicg_p_y_f64` | 48 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicg_init_r_f64` | 40 | 6152 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicgstab_1block_f64` | 80 | 6184 | 72 | 72/144 |
| `cmfd_resident.cu` | `coarse_bicg_p_f64` | 14 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicg_xr_f64` | 23 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_axpy_f64` | 12 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_axpby_f64` | 14 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_diag_mul_f64` | 12 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_jacobi_f64` | 25 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_spmv_f64` | 40 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_sub_sq_partials_f64` | 40 | 2048 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_delta_partials_f64` | 40 | 6144 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_dot3_partials_f64` | 40 | 6144 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_restrict_faces_f64` | 48 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_aggregate_nodes_1g_var_f64` | 64 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_aggregate_nodes_1g_f64` | 64 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_collapse_cells_1g_f64` | 40 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_prolong_var_f64` | 16 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_prolong_f64` | 18 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_scale_f64` | 8 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_scale_copy_f64` | 10 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_fission_f64` | 40 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_flat_init_f64` | 8 | 0 | 0 | 0/0 |
| `cram16_batched.cu` | `cram16_batched_ipf_f64` | 72 | 0 | 40 | 56/288 |
| `moc_2d_kernels.cu` | `moc_sweep_ray_batch_f64` | 33 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_shared_base_pcg_xr_precond_dots_beta_lanes_f32_f64` | 128 | 4100 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_shared_base_spmv_dot_alpha_lanes_f64` | 104 | 2052 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_shared_base_pcg_init_res_precond_lanes_f32_f64` | 172 | 6144 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_spmv_dot_alpha_lanes_f64` | 48 | 2052 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_pcg_init_res_precond_lanes_f32_f64` | 64 | 6144 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_spmv_dot_alpha_f64` | 40 | 2052 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_pcg_init_res_precond_f64_f64` | 48 | 6144 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_pcg_init_res_precond_f32_f64` | 48 | 6144 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_extract_diag_inv_f64` | 24 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_extract_diag_inv_f32` | 22 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_spmv_f64` | 40 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_init_scalars_tol_lanes_f64` | 40 | 6144 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_init_res_precond_lanes_f32_f64` | 60 | 6144 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_update_phi0_group_lanes_f64` | 22 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_group_scatter_rhs_lanes_f64` | 38 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_copy_lanes_f64` | 14 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_update_p_lanes_f64` | 20 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_xr_precond_dots_beta_lanes_f32_f64` | 64 | 4100 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_bsr2x2_spmv_dot_alpha_lanes_f64` | 48 | 2052 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_xr_precond_dots_beta_f64_f64` | 40 | 4100 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_xr_precond_dots_beta_f32_f64` | 40 | 4100 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_bsr2x2_spmv_dot_alpha_f64` | 40 | 2052 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_finalize_beta_devtol_f64` | 38 | 4096 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_init_scalars_tol_f64` | 40 | 6144 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_init_res_precond_f64_f64` | 48 | 6144 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_init_res_precond_f32_f64` | 48 | 6144 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_update_phi0_group_f64` | 18 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_group_scatter_rhs_f64` | 36 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_init_phi0_cell_all_f64` | 14 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_extract_diag_inv_f64` | 22 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_extract_diag_inv_f32` | 22 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_update_p_dev_f64` | 12 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_finalize_beta_f64` | 38 | 4096 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_xr_precond_dots_dev_f32_f64` | 40 | 4096 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_finalize_alpha_f64` | 36 | 2048 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_bsr2x2_spmv_and_dot_dev_f64` | 40 | 2048 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_pcg_init_scalars_f64` | 38 | 4096 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_precond_and_dots_f32_f64` | 40 | 4096 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_bsr2x2_spmv_and_dot_f64` | 40 | 2048 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_reconstruct_pins_f64` | 30 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_vec_axpy_f64` | 12 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_bsr2x2_diag_precond_f32_f64` | 25 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_bsr2x2_spmv_f64` | 40 | 0 | 0 | 0/0 |
| `subchannel_th.cu` | `subchannel_reduce_sa_feedback_f64` | 39 | 0 | 0 | 0/0 |
| `subchannel_th.cu` | `subchannel_pin_tdma_scaled_f64` | 128 | 0 | 2304 | 0/0 |
| `subchannel_th.cu` | `subchannel_pin_tdma_f64` | 128 | 0 | 2304 | 0/0 |
| `subchannel_th.cu` | `subchannel_axial_march_scaled_block_f64` | 64 | 8240 | 0 | 0/0 |
| `subchannel_th.cu` | `subchannel_axial_march_block_f64` | 48 | 8240 | 48 | 48/48 |
| `advance_track.cu` | `advance_track_and_tally` | 62 | 0 | 0 | 0/0 |
| `advance_track.cu` | `advance_track` | 44 | 0 | 0 | 0/0 |
| `collision.cu` | `resample_fission_bank` | 44 | 0 | 40 | 0/0 |
| `collision.cu` | `scan_u32_add` | 10 | 0 | 0 | 0/0 |
| `collision.cu` | `scan_u32_top` | 40 | 0 | 0 | 0/0 |
| `collision.cu` | `scan_u32_blocks` | 12 | 1024 | 0 | 0/0 |
| `collision.cu` | `seed_source_bank` | 40 | 0 | 40 | 0/0 |
| `collision.cu` | `build_round_flags` | 10 | 0 | 0 | 0/0 |
| `collision.cu` | `collision_ce` | 56 | 0 | 40 | 0/0 |
| `collision.cu` | `collision` | 54 | 0 | 40 | 0/0 |
| `surface_cross.cu` | `surface_cross_csg` | 48 | 0 | 0 | 0/0 |
| `surface_cross.cu` | `geom_distance_csg` | 54 | 0 | 0 | 0/0 |
| `surface_cross.cu` | `surface_cross` | 39 | 0 | 0 | 0/0 |
| `xs_lookup.cu` | `energy_bit_scatter` | 14 | 0 | 0 | 0/0 |
| `xs_lookup.cu` | `energy_bit_flag` | 10 | 0 | 0 | 0/0 |
| `xs_lookup.cu` | `energy_bucket_keys` | 22 | 0 | 0 | 0/0 |
| `xs_lookup.cu` | `xs_lookup_hashed` | 30 | 0 | 0 | 0/0 |
| `xs_lookup.cu` | `xs_lookup` | 31 | 0 | 0 | 0/0 |
| `compact_queue.cu` | `compact_queue` | 20 | 0 | 0 | 0/0 |
| `compact_queue.cu` | `compact_queue_scan_blocks` | 40 | 2112 | 0 | 0/0 |
| `compact_queue.cu` | `compact_queue_block_scan` | 28 | 32 | 0 | 0/0 |
| `reduce_tallies.cu` | `reduce_tallies` | 16 | 3072 | 0 | 0/0 |
| `reduce_tallies.cu` | `reduce_tallies_pass1` | 30 | 2048 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_quad_merge_depth_f32` | 40 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_quad_leaf_f32` | 32 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_gas_flags` | 16 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_merge_h_depth` | 14 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_h_leaf` | 14 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_merge_depth` | 36 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_aabb_leaf_full` | 36 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_max_depth` | 11 | 1024 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_compute_depths` | 10 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_compute_skip` | 11 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_init_parents` | 20 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_init_leaf_links` | 10 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_radix_scatter` | 30 | 1024 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_radix_add_offsets` | 10 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_radix_scan_top` | 22 | 1024 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_radix_scan_tile` | 21 | 1024 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_radix_hist` | 40 | 1024 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_morton_init` | 24 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_bbox_finalize` | 72 | 12288 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_bbox_block` | 30 | 12288 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_aabb_merge` | 48 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_aabb_leaf` | 32 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_karras_ranges` | 18 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_morton_codes` | 20 | 0 | 0 | 0/0 |
| `galaxy_nbody.cu` | `galaxy_kick_close` | 30 | 0 | 0 | 0/0 |
| `galaxy_nbody.cu` | `galaxy_kick_drift` | 32 | 0 | 0 | 0/0 |
| `galaxy_nbody.cu` | `galaxy_direct_accel` | 44 | 8192 | 0 | 0/0 |
| `galaxy_sph.cu` | `galaxy_kdk_hydro_close` | 28 | 0 | 0 | 0/0 |
| `galaxy_sph.cu` | `galaxy_kdk_hydro_step` | 30 | 0 | 0 | 0/0 |
| `galaxy_sph.cu` | `galaxy_sph_cool_sfr` | 36 | 0 | 0 | 0/0 |
| `galaxy_sph.cu` | `galaxy_sph_forces` | 85 | 0 | 0 | 0/0 |
| `galaxy_sph.cu` | `galaxy_sph_density_h` | 80 | 0 | 0 | 0/0 |
| `galaxy_tree.cu` | `galaxy_tree_accel_quad_f32` | 53 | 0 | 0 | 0/0 |
| `galaxy_tree.cu` | `galaxy_tree_accel` | 48 | 0 | 0 | 0/0 |
| `galaxy_volrt.cu` | `galaxy_volrt_agn_pass` | 128 | 0 | 40 | 0/0 |
| `galaxy_volrt.cu` | `galaxy_volrt_star_attenuate` | 92 | 0 | 40 | 0/0 |
| `galaxy_volrt.cu` | `galaxy_volrt_composite_sky_f32` | 120 | 0 | 40 | 0/0 |
| `galaxy_volrt.cu` | `galaxy_volrt_occ_mask` | 24 | 0 | 0 | 0/0 |
| `galaxy_volrt.cu` | `galaxy_volrt_render_nested` | 128 | 0 | 40 | 0/0 |
| `galaxy_volrt.cu` | `galaxy_volrt_track` | 96 | 0 | 40 | 0/0 |
| `galaxy_volrt.cu` | `galaxy_volrt_majorant` | 40 | 0 | 0 | 0/0 |
| `galaxy_volrt.cu` | `galaxy_volrt_deposit` | 74 | 0 | 0 | 0/0 |
| `grrt_kerr.cu` | `grrt_kerr_grmhd_trace` | 202 | 0 | 64 | 0/0 |
| `grrt_kerr.cu` | `grrt_kerr_slowlight_trace` | 246 | 0 | 64 | 0/0 |
| `grrt_kerr.cu` | `grrt_kerr_accumulate_chunk` | 36 | 0 | 0 | 0/0 |
| `grrt_kerr.cu` | `grrt_kerr_shade_escaped` | 88 | 0 | 64 | 0/0 |
| `grrt_kerr.cu` | `grrt_kerr_step` | 186 | 0 | 208 | 0/0 |
| `grrt_kerr.cu` | `grrt_kerr_init_rays` | 52 | 0 | 0 | 0/0 |
| `grrt_kerr_pol.cu` | `grrt_kerr_pol_trace` | 176 | 0 | 0 | 0/0 |
| `grrt_kerr_pol.cu` | `grrt_kerr_pol_transport` | 88 | 0 | 0 | 0/0 |
| `grrt_kerr_pol.cu` | `grrt_kerr_pol_step` | 78 | 0 | 40 | 0/0 |
| `grrt_woodcock.cu` | `grrt_accumulate_chunk` | 36 | 0 | 0 | 0/0 |
| `grrt_woodcock.cu` | `grrt_woodcock_step` | 206 | 0 | 64 | 0/0 |
| `grrt_woodcock.cu` | `grrt_init_rays` | 40 | 0 | 0 | 0/0 |
| `postproc_bloom.cu` | `postproc_tonemap_u8` | 40 | 0 | 0 | 0/0 |
| `postproc_bloom.cu` | `postproc_accum_up` | 40 | 0 | 0 | 0/0 |
| `postproc_bloom.cu` | `postproc_blur_v` | 38 | 0 | 0 | 0/0 |
| `postproc_bloom.cu` | `postproc_blur_h` | 39 | 0 | 0 | 0/0 |
| `postproc_bloom.cu` | `postproc_down2` | 24 | 0 | 0 | 0/0 |
| `postproc_bloom.cu` | `postproc_bright_down2` | 26 | 0 | 0 | 0/0 |
| `postproc_bloom.cu` | `postproc_regrade_hdr` | 44 | 0 | 0 | 0/0 |
| `stars_rt.cu` | `stars_supernova_trace` | 136 | 0 | 64 | 0/0 |
| `stars_rt.cu` | `stars_photosphere_trace` | 146 | 0 | 88 | 0/0 |
| `stars_rt.cu` | `stars_pulsar_trace` | 146 | 0 | 64 | 0/0 |
| `stars_rt.cu` | `stars_tde_trace` | 156 | 0 | 64 | 0/0 |

## 2. `atome-nuclear` CUDA Microbenchmark (`gpu_micro_bench.csv`)

| Kernel | Scale | Min (ms) | Median (ms) | P95 (ms) | BW (GB/s) | Eff (%) | VRAM (MiB) | Gate |
| :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: | :---: |
| `spmv_bsr` | `220560cells` | 0.048 | 0.050 | 0.052 | 749.04 | 249.7 | 260.0 | **INFO** |
| `spmv_dot` | `220560cells` | 0.055 | 0.057 | 0.059 | 716.32 | 238.8 | 260.0 | **INFO** |
| `pcg_1g` | `220560cells_g0` | 5.126 | 6.282 | 6.296 | 570.92 | 190.3 | 1412.0 | **INFO** |
| `scatter_33g` | `220560x33G` | 0.772 | 0.776 | 0.780 | 300.07 | 100.0 | 1412.0 | **INFO** |
| `spx33g_sp3` | `220560x33G` | 2721.023 | 2721.023 | 2721.023 | 0.43 | 0.1 | 2244.0 | **FAIL** |
| `pin_recon` | `117493pins` | 0.011 | 0.012 | 0.013 | 153.88 | 51.3 | 228.0 | **INFO** |
| `cram16` | `2048z_16n` | 2.555 | 2.569 | 2.587 | 3.78 | 1.3 | 228.0 | **INFO** |
| `pcie_h2d` | `111.1MiB` | 24.701 | 25.098 | 25.367 | 4.64 | 1.6 | 324.0 | **INFO** |
| `pcie_d2h` | `111.1MiB` | 24.632 | 25.096 | 25.641 | 4.64 | 1.6 | 324.0 | **INFO** |
| `th_mox_fluid` | `358SAx40L` | 343.880 | 343.980 | 344.038 | 0.45 | 0.1 | 626.0 | **INFO** |
| `th_mox_tdma` | `97018pins` | 500.907 | 501.627 | 504.276 | 0.43 | 0.1 | 626.0 | **INFO** |
| `th_rb_fluid` | `225SAx40L` | 42.134 | 42.150 | 42.168 | 0.79 | 0.3 | 370.0 | **INFO** |
| `th_rb_tdma` | `20475pins` | 76.899 | 76.923 | 76.940 | 0.60 | 0.2 | 370.0 | **INFO** |

### 2b. ATG 5-Insight GPU Summary (`atg_vs_wave4_summary.csv`)

| Insight | Metric | Wave 4 Baseline | ATG Result | Verdict |
| :--- | :--- | :--- | :--- | :---: |
| `Insight 1 (INT8->i64->FP64)` | CPU Ozaki S=8 parity | FP64 exact (CPU mode) | err=4.43e-16 (run on G4 for speed) | **CERTIFIED_PARITY** |
| `Insight 2 (SN P3 ATG-TT)` | weighted eps=1e-5 angular flux | 5.21 GiB dense | 1.13x (5.21 GiB)  ·  dk=0.000 pcm | **TUNE_EPS** |
| `Insight 3 (ATG-Screened BEPU)` | Wilks max recall (N=93, p=60) | 93 exact solves | 59 exact solves  ·  recall=1 | **CERTIFIED_FAST** |
| `Insight 4 (Bondarenko 4D PAV-TT)` | 10 nuclides, 33G (CSR scatter kept) | 1.00x dense f_factors | best=15.71x  ·  accepted=20  ·  mono_viol=0 | **PRODUCTION_WIN** |
| `Insight 5 (Trajectory ATG-TT)` | eps=1e-6, b=23 burnup flux | 1.00x dense FP64 | 24.86x compressed | **KEEP_CANDIDATE** |

## 3. `atome-continuous-mc` GPU Weak Scaling & Sort Ablation

| Order | Histories/batch | Active h | Rate (p/s) | Wall (s) | Speedup vs CPU |
| :--- | ---: | ---: | ---: | ---: | :---: |
| `stable` | 10000 | 60000 | 137923.7 | 0.4350 | 0.07x |
| `energy` | 10000 | 60000 | 89540.1 | 0.6701 | 0.04x |
| `stable` | 100000 | 600000 | 994635.1 | 0.6032 | 0.48x |
| `energy` | 100000 | 600000 | 527840.5 | 1.1367 | 0.25x |
| `stable` | 1000000 | 6000000 | 2320279.4 | 2.5859 | 1.13x |
| `energy` | 1000000 | 6000000 | 1126921.3 | 5.3242 | 0.54x |

## 4a. `atome-astro` Stars (1080p Kernel-Only)

| Workload | Dims | Min (ms) | Median (ms) | P95 (ms) | mrays/s | D2H (ms) | Est 18K (s) |
| :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `tde_stream` | 1920x1080 | 17691.695 | 17696.060 | 17698.212 | 0.1172 | 18.816 | 1933.66 |
| `pulsar_sly4` | 1920x1080 | 506.587 | 506.679 | 506.737 | 4.0925 | 17.419 | 55.37 |
| `star_solar` | 1920x1080 | 136.115 | 136.157 | 136.217 | 15.2295 | 10.375 | 14.88 |
| `star_wolf_rayet` | 1920x1080 | 789.600 | 790.005 | 794.013 | 2.6248 | 10.397 | 86.32 |
| `type_ii_supernova` | 1920x1080 | 742.583 | 742.898 | 743.079 | 2.7912 | 10.603 | 81.18 |
| `snia_w7` | 1920x1080 | 1111.699 | 1113.045 | 1114.261 | 1.8630 | 10.972 | 121.62 |
| `kilonova_gw170817` | 1920x1080 | 686.120 | 687.036 | 687.445 | 3.0182 | 10.192 | 75.07 |

## 4c. `atome-astro` Black Hole GPU Suite

| Benchmark | Backend | Dims | Wall (ms) | Throughput | Speedup vs CPU |
| :--- | :---: | :---: | ---: | ---: | :---: |
| `schwarzschild_grrt` | cpu | 256x144 | 243.95 | 0.6045 mrays/s | 0.8x |
| `kerr_grrt` | cpu | 256x144 | 826.90 | 0.1783 mrays/s | 0.9x |
| `kerr_slowlight_flare` | cpu | 256x144 | 1057.53 | 0.1394 mrays/s | 0.8x |
| `kerr_grmhd_mad` | cpu | 256x144 | 814.37 | 0.0905 mrays/s | 0.6x |
| `kerr_pol_230ghz` | cpu | 128x128 | 309.67 | 0.0529 mrays/s | 0.7x |
| `postproc_bloom_ppm` | cpu | 1280x720 | 88.92 | 10.3646 mpx/s | 0.9x |
| `schwarzschild_grrt` | gpu | 256x144 | 55.15 | 2.6737 mrays/s | 3.6x |
| `schwarzschild_grrt_1080p` | gpu | 1920x1080 | 6371.80 | 5.2069 mrays/s | — |
| `kerr_grrt` | gpu | 256x144 | 180.85 | 0.8153 mrays/s | 3.9x |
| `kerr_grrt_1080p` | gpu | 1920x1080 | 30947.97 | 1.0720 mrays/s | — |
| `kerr_pol_step_kernel` | gpu | 256x256 | 6.20 | 676.9474 msteps/s | — |
| `kerr_slowlight_flare` | gpu | 256x144 | 198.82 | 0.7417 mrays/s | 4.2x |
| `kerr_grmhd_mad` | gpu | 256x144 | 130.26 | 0.5660 mrays/s | 3.9x |
| `kerr_pol_230ghz` | gpu | 128x128 | 55.98 | 0.2927 mrays/s | 3.6x |
| `postproc_bloom_ppm` | gpu | 1280x720 | 12.81 | 71.9372 mpx/s | 6.2x |

## 4d. `atome-astro` Galaxy GPU Suite

| Benchmark | Backend | N | ms/step | Throughput | Speedup vs CPU |
| :--- | :---: | ---: | ---: | ---: | :---: |
| `direct_nbody` | cpu | 2048 | 43.20 | 23.150 steps/s | 0.4x |
| `lbvh_gravity` | cpu | 4096 | 11.82 | 84.574 steps/s | 0.6x |
| `lbvh_quad_f32_gravity` | cpu | 4096 | 9.12 | 109.714 steps/s | 0.7x |
| `sph_coupled` | cpu | 2048 | 7.29 | 137.218 steps/s | 0.6x |
| `karras_build` | cpu | 4096 | 2.66 | 1537.253 kpart/s | 0.6x |
| `volrt_tiny_320x180` | cpu | 2048 | 436.45 | 0.132 mrays/s | 0.4x |
| `hubble_splat_720p` | cpu | 4096 | 816.23 | 1.129 mpx/s | 0.6x |
| `direct_nbody` | gpu | 2048 | 6.08 | 164.483 steps/s | 2.7x |
| `direct_nbody` | gpu | 16384 | 97.12 | 10.296 steps/s | — |
| `lbvh_gravity` | gpu | 4096 | 5.65 | 176.857 steps/s | 1.2x |
| `lbvh_gravity` | gpu | 16384 | 13.59 | 73.607 steps/s | — |
| `lbvh_gravity` | gpu | 65536 | 45.97 | 21.752 steps/s | — |
| `lbvh_quad_f32_gravity` | gpu | 4096 | 7.71 | 129.779 steps/s | 0.8x |
| `lbvh_quad_f32_gravity` | gpu | 16384 | 18.18 | 54.991 steps/s | — |
| `lbvh_quad_f32_gravity` | gpu | 65536 | 56.87 | 17.583 steps/s | — |
| `sph_coupled` | gpu | 4096 | 30.40 | 32.890 steps/s | — |
| `sph_coupled` | gpu | 16384 | 62.36 | 16.036 steps/s | — |
| `sph_coupled` | gpu | 65536 | 144.91 | 6.901 steps/s | — |
| `volrt_standard_raw_1080p` | gpu | 16384 | 1367.15 | 1.517 mrays/s | — |
| `volrt_standard_1080p` | gpu | 16384 | 1518.75 | 1.365 mrays/s | — |
| `volrt_high_1080p` | gpu | 16384 | 1797.24 | 1.154 mrays/s | — |

## 5. GPU Hardware Counters (NCU: All 3 Layers — L1/L2 Cache Misses & Warp Branch Divergence)

| Layer | Target | Kernel | Launches | Dur (µs) | SM % | DRAM % | L1 Miss % | L2 Miss % | Branch Eff % | Div Br | Active Thr/Warp | Not-Pred-Off | Occ % | Regs | Spills |
| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `astro` | `bh` | `grrt_kerr_step` | 12 | 10419.25 | 1.33 | 0.01 | 1.61 | 4.70 | 97.14 | 4.46 | 10.07 | 9.80 | 6.43 | 186 | 0 |
| `astro` | `galaxy` | `galaxy_lbvh_karras_ranges` | 1 | 24.19 | 9.27 | 2.06 | 8.18 | 33.98 | 82.94 | 38.87 | 12.98 | 11.53 | 12.01 | 18 | 0 |
| `astro` | `galaxy` | `galaxy_lbvh_merge_depth` | 15 | 15.07 | 7.93 | 9.71 | 54.93 | 63.99 | 100.00 | 0.00 | 10.73 | 10.13 | 13.47 | 36 | 0 |
| `astro` | `stars` | `stars_photosphere_trace` | 2 | 94966.38 | 81.23 | 0.00 | 7.79 | 3.23 | 97.55 | 984.60 | 27.45 | 27.19 | 11.04 | 146 | 0 |
| `astro` | `stars` | `stars_pulsar_trace` | 1 | 99280.48 | 83.95 | 0.00 | 12.60 | 3.19 | 97.72 | 1917.98 | 28.83 | 28.15 | 14.66 | 146 | 0 |
| `astro` | `stars` | `stars_supernova_trace` | 3 | 157635.46 | 82.15 | 0.00 | 7.97 | 6.00 | 96.18 | 3820.99 | 27.07 | 26.84 | 13.73 | 136 | 0 |
| `astro` | `stars` | `stars_tde_trace` | 1 | 3346213.54 | 84.95 | 0.00 | 0.02 | 1.62 | 99.96 | 1466.89 | 30.99 | 29.03 | 16.08 | 156 | 0 |
| `mc` | `spx100k` | `advance_track_and_tally` | 1 | 221.95 | 76.07 | 23.07 | 75.29 | 61.84 | 91.33 | 24.52 | 31.40 | 28.70 | 55.42 | 62 | 0 |
| `mc` | `spx100k` | `build_round_flags` | 1 | 7.65 | 8.99 | 38.71 | 92.58 | 84.98 | 0.00 | 0.00 | 32.00 | 27.43 | 76.90 | 16 | 0 |
| `mc` | `spx100k` | `collision_ce` | 1 | 398.78 | 72.88 | 9.81 | 60.53 | 59.01 | 93.00 | 38.24 | 10.53 | 9.95 | 52.05 | 56 | 0 |
| `mc` | `spx100k` | `compact_queue` | 4 | 8.54 | 16.41 | 39.38 | 94.61 | 41.71 | 100.00 | 0.00 | 32.00 | 25.41 | 72.74 | 20 | 0 |
| `mc` | `spx100k` | `compact_queue_block_scan` | 4 | 7.17 | 21.62 | 5.48 | 99.44 | 11.09 | 98.57 | 1.69 | 31.52 | 26.85 | 69.90 | 27 | 0 |
| `mc` | `spx100k` | `compact_queue_scan_blocks` | 3 | 10.62 | 0.45 | 0.29 | 100.00 | 24.07 | 98.75 | 0.00 | 31.89 | 18.51 | 16.24 | 40 | 0 |
| `mc` | `spx100k` | `energy_bit_flag` | 3 | 5.70 | 7.41 | 25.64 | 87.46 | 74.28 | 0.00 | 0.00 | 32.00 | 30.32 | 74.52 | 16 | 0 |
| `mc` | `spx100k` | `energy_bit_scatter` | 3 | 9.82 | 9.93 | 50.06 | 100.00 | 60.74 | 0.00 | 0.00 | 32.00 | 29.94 | 77.68 | 16 | 0 |
| `mc` | `spx100k` | `energy_bucket_keys` | 1 | 57.47 | 66.47 | 7.52 | 96.24 | 71.46 | 100.00 | 0.00 | 31.99 | 26.00 | 69.06 | 22 | 0 |
| `mc` | `spx100k` | `geom_distance_csg` | 1 | 57.70 | 56.26 | 44.60 | 95.46 | 71.10 | 100.00 | 0.00 | 32.00 | 30.40 | 57.15 | 54 | 0 |
| `mc` | `spx100k` | `surface_cross_csg` | 1 | 7.94 | 5.24 | 37.80 | 100.00 | 90.17 | 0.00 | 0.00 | 32.00 | 28.00 | 67.75 | 48 | 0 |
| `mc` | `spx100k` | `xs_lookup` | 1 | 69.89 | 74.49 | 8.41 | 84.61 | 26.19 | 100.00 | 0.00 | 32.00 | 28.85 | 71.03 | 31 | 0 |
| `nuclear` | `cram` | `cram16_batched_ipf_f64` | 1 | 6391.65 | 17.54 | 0.09 | 51.32 | 0.34 | 99.95 | 1.79 | 31.96 | 30.97 | 8.30 | 80 | 0 |
| `nuclear` | `pcg` | `sp3_pcg_init_scalars_tol_f64` | 1 | 10.43 | 0.49 | 1.29 | 94.48 | 44.74 | 97.73 | 0.01 | 28.91 | 27.74 | 12.45 | 40 | 0 |
| `nuclear` | `pcg` | `sp3_pcg_update_p_dev_f64` | 4 | 31.78 | 30.52 | 81.49 | 62.58 | 66.40 | 0.00 | 0.00 | 32.00 | 30.06 | 82.35 | 16 | 0 |
| `nuclear` | `pcg` | `sp3_pcg_xr_precond_dots_beta_f32_f64` | 5 | 101.44 | 60.32 | 66.11 | 42.45 | 53.05 | 98.00 | 3.72 | 31.40 | 27.16 | 93.28 | 40 | 0 |
| `nuclear` | `pin_atg` | `atg_fp64_gemm_batched_ref` | 1 | 1912.93 | 83.44 | 12.75 | 5.33 | 26.61 | 100.00 | 0.00 | 32.00 | 30.18 | 97.03 | 37 | 0 |
| `nuclear` | `pin_atg` | `atg_ozaki_gemm_batched_s8_f64` | 3 | 1316.58 | 87.91 | 14.93 | 0.94 | 21.83 | 100.00 | 0.00 | 32.00 | 30.30 | 93.32 | 37 | 0 |
| `nuclear` | `pin_atg` | `atg_ozaki_gemm_tiled_s8_f64` | 3 | 4206.66 | 32.08 | 26.44 | 72.06 | 0.90 | 99.51 | 114.76 | 30.93 | 25.72 | 78.11 | 48 | 0 |
| `nuclear` | `pin_atg` | `sp3_reconstruct_pins_f64` | 1 | 24.32 | 65.91 | 16.34 | 67.35 | 45.84 | 97.04 | 1.54 | 31.60 | 28.50 | 77.37 | 30 | 0 |
| `nuclear` | `spmv` | `sp3_compact_extract_diag_inv_f32` | 1 | 65.31 | 69.46 | 39.94 | 27.71 | 35.79 | 100.00 | 0.00 | 32.00 | 30.77 | 85.40 | 22 | 0 |
| `nuclear` | `spmv` | `sp3_compact_spmv_dot_alpha_f64` | 1 | 183.10 | 42.86 | 80.55 | 47.61 | 37.59 | 75.67 | 95.58 | 25.82 | 22.97 | 93.85 | 40 | 0 |
| `nuclear` | `spmv` | `sp3_compact_spmv_f64` | 1 | 173.57 | 35.26 | 86.21 | 45.29 | 39.93 | 60.83 | 150.52 | 22.28 | 21.44 | 89.01 | 40 | 0 |
| `nuclear` | `th` | `subchannel_axial_march_block_f64` | 2 | 485700.11 | 80.16 | 0.06 | 16.97 | 2.09 | 93.43 | 57762.47 | 17.06 | 16.02 | 46.62 | 64 | 95612 |
| `nuclear` | `th` | `subchannel_pin_tdma_f64` | 2 | 731270.66 | 81.25 | 8.70 | 58.91 | 2.40 | 99.97 | 386.67 | 31.04 | 29.91 | 27.18 | 128 | 0 |

