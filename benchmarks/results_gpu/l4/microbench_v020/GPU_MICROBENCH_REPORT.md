# Atome Ecosystem — Full GPU Microbenchmark Report

- **GPU:** `NVIDIA L4` (`sm_89`, `23034 MiB` VRAM, driver `580.82.07`)
- **Clocks / Power:** `2040 MHz, 6251 MHz` | `72.00 W`
- **CPU Baseline:** `/content/atome_work/atome-results/benchmarks/results_cpu/apple_m2/cpu_microbench_master.csv`

## 1. `ptxas` All-Kernel Register & Spill Audit

| File | Entry | Regs | SMEM (B) | Stack (B) | Spill S/L |
| :--- | :--- | ---: | ---: | ---: | :---: |
| `atg_int8_kernels.cu` | `atg_fp64_gemm_batched_ref` | 37 | 0 | 0 | 0/0 |
| `atg_int8_kernels.cu` | `atg_ozaki_gemm_tiled_s8_f64` | 210 | 18432 | 0 | 0/0 |
| `atg_int8_kernels.cu` | `atg_ozaki_gemm_batched_s8_f64` | 37 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_transpose_cg_to_gc_f64` | 28 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicg_xr_rho_f64` | 40 | 6148 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicg_spmv_ts_f64` | 40 | 6148 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicg_s_z_f64` | 42 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicg_spmv_rv_f64` | 40 | 6148 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicg_p_y_f64` | 48 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicg_init_r_f64` | 40 | 6152 | 0 | 0/0 |
| `cmfd_resident.cu` | `coarse_bicgstab_1block_f64` | 128 | 6240 | 0 | 0/0 |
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
| `cmfd_resident.cu` | `cmfd_restrict_faces_gm_f64` | 64 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_restrict_faces_f64` | 48 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_aggregate_nodes_1g_var_f64` | 64 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_aggregate_nodes_1g_f64` | 64 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_collapse_cells_1g_gm_f64` | 44 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_collapse_cells_1g_f64` | 40 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_prolong_var_f64` | 16 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_prolong_f64` | 18 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_scale_f64` | 8 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_scale_copy_f64` | 10 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_fission_gm_f64` | 40 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_fission_f64` | 40 | 0 | 0 | 0/0 |
| `cmfd_resident.cu` | `cmfd_flat_init_f64` | 8 | 0 | 0 | 0/0 |
| `cram16_batched.cu` | `cram16_batched_ipf_warp_f64` | 72 | 18944 | 8 | 0/0 |
| `cram16_batched.cu` | `cram16_batched_ipf_f64` | 92 | 0 | 8 | 0/0 |
| `moc_2d_kernels.cu` | `moc_sweep_ray_batch_f64` | 33 | 0 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_shared_base_pcg_xr_precond_dots_beta_lanes_f32_f64` | 128 | 4100 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_shared_base_spmv_dot_alpha_lanes_f64` | 104 | 2052 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_shared_base_pcg_init_res_precond_lanes_f32_f64` | 172 | 6144 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_spmv_dot_alpha_lanes_f64` | 44 | 2052 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_pcg_init_res_precond_lanes_f32_f64` | 62 | 6144 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_spmv_dot_alpha_f64` | 40 | 2052 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_pcg_init_res_precond_f64_f64` | 40 | 6144 | 0 | 0/0 |
| `sp3_bsr_kernels.cu` | `sp3_compact_pcg_init_res_precond_f32_f64` | 40 | 6144 | 0 | 0/0 |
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
| `subchannel_th.cu` | `subchannel_pin_tdma_scaled_f64` | 157 | 2048 | 3296 | 0/0 |
| `subchannel_th.cu` | `subchannel_pin_tdma_f64` | 155 | 2048 | 3296 | 0/0 |
| `subchannel_th.cu` | `subchannel_axial_march_scaled_block_f64` | 80 | 8240 | 0 | 0/0 |
| `subchannel_th.cu` | `subchannel_axial_march_block_f64` | 80 | 8240 | 0 | 0/0 |
| `advance_track.cu` | `advance_track_and_tally` | 62 | 0 | 0 | 0/0 |
| `advance_track.cu` | `advance_track` | 44 | 0 | 0 | 0/0 |
| `collision.cu` | `resample_fission_bank` | 44 | 0 | 40 | 0/0 |
| `collision.cu` | `scan_u32_add` | 10 | 0 | 0 | 0/0 |
| `collision.cu` | `scan_u32_top` | 40 | 0 | 0 | 0/0 |
| `collision.cu` | `scan_u32_blocks` | 12 | 1024 | 0 | 0/0 |
| `collision.cu` | `seed_source_bank` | 40 | 0 | 40 | 0/0 |
| `collision.cu` | `build_collision_flags` | 10 | 0 | 0 | 0/0 |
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
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_quad_merge_upper_f32` | 44 | 1060 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_merge_h_upper` | 16 | 1060 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_merge_upper` | 36 | 1060 | 0 | 0/0 |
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
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_karras_ranges` | 16 | 0 | 0 | 0/0 |
| `galaxy_lbvh_build.cu` | `galaxy_lbvh_morton_codes` | 20 | 0 | 0 | 0/0 |
| `galaxy_nbody.cu` | `galaxy_kick_close` | 30 | 0 | 0 | 0/0 |
| `galaxy_nbody.cu` | `galaxy_kick_drift` | 32 | 0 | 0 | 0/0 |
| `galaxy_nbody.cu` | `galaxy_direct_accel` | 44 | 8192 | 0 | 0/0 |
| `galaxy_sph.cu` | `galaxy_kdk_hydro_close` | 28 | 0 | 0 | 0/0 |
| `galaxy_sph.cu` | `galaxy_kdk_hydro_step` | 30 | 0 | 0 | 0/0 |
| `galaxy_sph.cu` | `galaxy_sph_cool_sfr` | 36 | 0 | 0 | 0/0 |
| `galaxy_sph.cu` | `galaxy_sph_forces` | 90 | 0 | 0 | 0/0 |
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
| `galaxy_volrt.cu` | `galaxy_volrt_deposit` | 76 | 0 | 0 | 0/0 |
| `grrt_kerr.cu` | `grrt_kerr_grmhd_trace` | 202 | 0 | 64 | 0/0 |
| `grrt_kerr.cu` | `grrt_kerr_slowlight_trace` | 246 | 0 | 64 | 0/0 |
| `grrt_kerr.cu` | `grrt_kerr_accumulate_chunk` | 36 | 0 | 0 | 0/0 |
| `grrt_kerr.cu` | `grrt_kerr_shade_escaped` | 88 | 0 | 64 | 0/0 |
| `grrt_kerr.cu` | `grrt_kerr_step` | 216 | 96 | 112 | 0/0 |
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
| `stars_rt.cu` | `stars_supernova_trace` | 124 | 2592 | 64 | 0/0 |
| `stars_rt.cu` | `stars_photosphere_trace` | 146 | 3840 | 88 | 0/0 |
| `stars_rt.cu` | `stars_pulsar_trace` | 146 | 0 | 64 | 0/0 |
| `stars_rt.cu` | `stars_tde_trace` | 128 | 3504 | 64 | 0/0 |

## 2. `atome-nuclear` CUDA Microbenchmark (`gpu_micro_bench.csv`)

| Kernel | Scale | Min (ms) | Median (ms) | P95 (ms) | BW (GB/s) | Eff (%) | VRAM (MiB) | Gate |
| :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: | :---: |
| `spmv_bsr` | `220560cells` | 0.042 | 0.043 | 0.046 | 873.04 | 291.0 | 262.0 | **INFO** |
| `spmv_dot` | `220560cells` | 0.057 | 0.058 | 0.059 | 703.75 | 234.6 | 262.0 | **INFO** |
| `pcg_1g` | `220560cells_g0` | 5.803 | 6.698 | 6.762 | 535.44 | 178.5 | 1414.0 | **INFO** |
| `scatter_33g` | `220560x33G` | 0.772 | 0.774 | 0.777 | 300.86 | 100.3 | 1414.0 | **INFO** |
| `spx33g_sp3` | `220560x33G` | 2673.848 | 2673.848 | 2673.848 | 0.44 | 0.1 | 2310.0 | **FAIL** |
| `pin_recon` | `117493pins` | 0.011 | 0.012 | 0.014 | 153.88 | 51.3 | 230.0 | **INFO** |
| `cram16` | `2048z_16n` | 2.124 | 2.132 | 2.138 | 4.55 | 1.5 | 230.0 | **INFO** |
| `pcie_h2d` | `111.1MiB` | 24.180 | 24.271 | 24.659 | 4.80 | 1.6 | 326.0 | **INFO** |
| `pcie_d2h` | `111.1MiB` | 24.718 | 24.895 | 25.093 | 4.68 | 1.6 | 326.0 | **INFO** |
| `th_mox_fluid` | `358SAx40L` | 340.597 | 340.721 | 340.764 | 0.46 | 0.1 | 712.0 | **INFO** |
| `th_mox_tdma` | `97018pins` | 490.823 | 491.305 | 491.691 | 0.44 | 0.1 | 712.0 | **INFO** |
| `th_rb_fluid` | `225SAx40L` | 42.861 | 42.867 | 42.882 | 0.78 | 0.3 | 456.0 | **INFO** |
| `th_rb_tdma` | `20475pins` | 75.229 | 75.265 | 75.289 | 0.61 | 0.2 | 456.0 | **INFO** |

## 3. `atome-continuous-mc` GPU Weak Scaling & Sort Ablation

| Order | Histories/batch | Active h | Rate (p/s) | Wall (s) | Speedup vs CPU |
| :--- | ---: | ---: | ---: | ---: | :---: |
| `stable` | 10000 | 60000 | 142984.2 | 0.4196 | 0.09x |
| `energy` | 10000 | 60000 | 88720.7 | 0.6763 | 0.05x |
| `auto` | 10000 | 60000 | 142481.0 | 0.4211 | — |
| `stable` | 100000 | 600000 | 1013063.4 | 0.5923 | 0.38x |
| `energy` | 100000 | 600000 | 525457.4 | 1.1419 | 0.19x |
| `auto` | 100000 | 600000 | 999959.5 | 0.6000 | — |
| `stable` | 1000000 | 6000000 | 2514656.8 | 2.3860 | 0.94x |
| `energy` | 1000000 | 6000000 | 1227989.7 | 4.8860 | 0.45x |
| `auto` | 1000000 | 6000000 | 2512740.9 | 2.3878 | — |

## 4a. `atome-astro` Stars (1080p Kernel-Only)

| Workload | Dims | Min (ms) | Median (ms) | P95 (ms) | mrays/s | D2H (ms) | Est 18K (s) |
| :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `tde_stream` | 1920x1080 | 386.729 | 386.942 | 387.442 | 5.3589 | 36.005 | 42.28 |
| `pulsar_sly4` | 1920x1080 | 506.619 | 506.649 | 506.693 | 4.0928 | 35.911 | 55.36 |
| `star_solar` | 1920x1080 | 115.399 | 115.412 | 115.441 | 17.9669 | 26.988 | 12.61 |
| `star_wolf_rayet` | 1920x1080 | 602.982 | 603.001 | 603.012 | 3.4388 | 26.762 | 65.89 |
| `type_ii_supernova` | 1920x1080 | 596.489 | 597.646 | 598.548 | 3.4696 | 26.794 | 65.31 |
| `snia_w7` | 1920x1080 | 861.628 | 862.768 | 863.670 | 2.4034 | 26.630 | 94.28 |
| `kilonova_gw170817` | 1920x1080 | 543.224 | 544.384 | 545.627 | 3.8091 | 27.402 | 59.49 |

## 4c. `atome-astro` Black Hole GPU Suite

| Benchmark | Backend | Dims | Wall (ms) | Throughput | Speedup vs CPU |
| :--- | :---: | :---: | ---: | ---: | :---: |
| `schwarzschild_grrt` | cpu | 256x144 | 241.01 | 0.6118 mrays/s | 0.8x |
| `kerr_grrt` | cpu | 256x144 | 520.28 | 0.2834 mrays/s | 0.7x |
| `kerr_slowlight_flare` | cpu | 256x144 | 1045.61 | 0.1410 mrays/s | 0.8x |
| `kerr_grmhd_mad` | cpu | 256x144 | 790.06 | 0.0933 mrays/s | 0.8x |
| `kerr_pol_230ghz` | cpu | 128x128 | 285.09 | 0.0575 mrays/s | 0.7x |
| `postproc_bloom_ppm` | cpu | 1280x720 | 68.40 | 13.4731 mpx/s | 0.6x |
| `schwarzschild_grrt` | gpu | 256x144 | 54.57 | 2.7020 mrays/s | 3.7x |
| `schwarzschild_grrt_1080p` | gpu | 1920x1080 | 6372.02 | 5.2068 mrays/s | — |
| `kerr_grrt` | gpu | 256x144 | 180.80 | 0.8156 mrays/s | 1.9x |
| `kerr_grrt_1080p` | gpu | 1920x1080 | 29661.79 | 1.1185 mrays/s | — |
| `kerr_pol_step_kernel` | gpu | 256x256 | 6.13 | 683.7906 msteps/s | — |
| `kerr_slowlight_flare` | gpu | 256x144 | 198.85 | 0.7416 mrays/s | 4.2x |
| `kerr_grmhd_mad` | gpu | 256x144 | 131.30 | 0.5615 mrays/s | 4.5x |
| `kerr_pol_230ghz` | gpu | 128x128 | 55.95 | 0.2928 mrays/s | 3.7x |
| `postproc_bloom_ppm` | gpu | 1280x720 | 15.33 | 60.1095 mpx/s | 2.8x |

## 4d. `atome-astro` Galaxy GPU Suite

| Benchmark | Backend | N | ms/step | Throughput | Speedup vs CPU |
| :--- | :---: | ---: | ---: | ---: | :---: |
| `direct_nbody` | cpu | 2048 | 41.86 | 23.889 steps/s | 0.4x |
| `lbvh_gravity` | cpu | 4096 | 5.42 | 184.595 steps/s | 0.5x |
| `lbvh_quad_f32_gravity` | cpu | 4096 | 8.77 | 114.035 steps/s | 0.7x |
| `sph_coupled` | cpu | 2048 | 4.44 | 225.117 steps/s | 0.5x |
| `karras_build` | cpu | 4096 | 1.02 | 4008.510 kpart/s | 0.4x |
| `volrt_tiny_320x180` | cpu | 2048 | 400.47 | 0.144 mrays/s | 0.5x |
| `hubble_splat_720p` | cpu | 4096 | 754.36 | 1.222 mpx/s | 0.7x |
| `direct_nbody` | gpu | 2048 | 6.08 | 164.398 steps/s | 2.6x |
| `direct_nbody` | gpu | 16384 | 97.22 | 10.287 steps/s | — |
| `lbvh_gravity` | gpu | 4096 | 5.29 | 189.171 steps/s | 0.5x |
| `lbvh_gravity` | gpu | 16384 | 8.13 | 122.983 steps/s | — |
| `lbvh_gravity` | gpu | 65536 | 34.36 | 29.107 steps/s | — |
| `lbvh_quad_f32_gravity` | gpu | 4096 | 7.04 | 141.977 steps/s | 0.9x |
| `lbvh_quad_f32_gravity` | gpu | 16384 | 11.02 | 90.728 steps/s | — |
| `lbvh_quad_f32_gravity` | gpu | 65536 | 47.05 | 21.253 steps/s | — |
| `sph_coupled` | gpu | 4096 | 29.22 | 34.223 steps/s | — |
| `sph_coupled` | gpu | 16384 | 55.79 | 17.925 steps/s | — |
| `sph_coupled` | gpu | 65536 | 136.74 | 7.313 steps/s | — |
| `volrt_standard_raw_1080p` | gpu | 16384 | 1373.47 | 1.510 mrays/s | — |
| `volrt_standard_1080p` | gpu | 16384 | 1517.18 | 1.367 mrays/s | — |
| `volrt_high_1080p` | gpu | 16384 | 1797.00 | 1.154 mrays/s | — |

## 5. GPU Hardware Counters (NCU: All 3 Layers — L1/L2 Cache Misses & Warp Branch Divergence)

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

