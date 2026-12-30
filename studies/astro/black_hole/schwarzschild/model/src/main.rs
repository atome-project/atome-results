// SPDX-License-Identifier: MIT

//! Schwarzschild black hole study runner consuming `atome-astro`.
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary reports verification summary"
)]

use std::env;
use std::fmt::Write as _;
use std::fs;
use std::path::Path;

// - main section                                                                     - //

fn write_oracle_csv(out_dir: &Path) -> Result<(), String> {
    fs::create_dir_all(out_dir)
        .map_err(|e| format!("mkdir '{}': {e}", out_dir.display()))?;
    let rows = atome_astro::oracles::black_hole::run_bardeen_shadow_oracle(32);
    let mut csv = String::from(
        "spin,n_angles,max_rel_err,rms_rel_err,alpha_left_m,alpha_right_m,passed\n",
    );
    if let Some(s) = rows.first() {
        let _ = writeln!(
            csv,
            "{:.3},{},{:.6e},{:.6e},{:.6},{:.6},{}",
            s.spin,
            s.n_angles,
            s.max_rel_err,
            s.rms_rel_err,
            s.alpha_left_m,
            s.alpha_right_m,
            s.passed
        );
    }
    let path = out_dir.join("oracle_schwarzschild_shadow.csv");
    fs::write(&path, csv).map_err(|e| format!("write '{}': {e}", path.display()))
}

fn main() -> Result<(), String> {
    let args: Vec<String> = env::args().skip(1).collect();
    if let (Some(flag), Some(out_dir)) = (args.first(), args.get(1))
        && flag == "--emit-oracles"
    {
        write_oracle_csv(Path::new(out_dir))?;
        println!("Wrote Schwarzschild shadow oracle CSV to {out_dir}");
        return Ok(());
    }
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
