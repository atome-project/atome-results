// SPDX-License-Identifier: MIT

//! Schwarzschild black hole study runner consuming `atome-astro`.
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary reports verification summary"
)]

// - main section                                                                     - //

fn main() -> Result<(), String> {
    let cfg_path = schwarzschild_bh_model::default_config_path();
    let cfg = schwarzschild_bh_model::load_config(&cfg_path)?;
    let s = schwarzschild_bh_model::run_schwarzschild_verification(&cfg)?;
    println!(
        "Verified {} (max_ulp={} mismatched={} red_bits=0x{:016x} \
         real={} virtual={} boundary={} horizon={} sha256={})",
        s.study_id,
        s.max_ulp_diff,
        s.mismatched_channels,
        s.red_bits,
        s.real_collisions,
        s.virtual_collisions,
        s.boundary_events,
        s.horizon_absorptions,
        s.ppm_sha256
    );
    Ok(())
}
