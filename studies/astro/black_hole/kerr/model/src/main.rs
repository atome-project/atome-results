// SPDX-License-Identifier: MIT

//! Rotating Kerr black hole study runner consuming `atome-astro`.
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary reports Bardeen shadow and parity summary"
)]

use std::env;
use std::fmt::Write as _;
use std::fs;
use std::path::Path;

// - main section                                                                     - //

fn write_shadow_csv(path: &Path, mass: f64) -> Result<(), String> {
    let mut csv = String::from(
        "spin,r_plus_m,r_isco_m,alpha_left_m,alpha_right_m,shadow_width_m,\
         centroid_shift_m,max_abs_h,max_abs_dly\n",
    );
    for spin in [0.0_f64, 0.6, 0.998] {
        let r = kerr_bh_model::evaluate_bardeen_shadow(mass, spin)?;
        let width = r.alpha_right_m - r.alpha_left_m;
        let shift = f64::midpoint(r.alpha_left_m, r.alpha_right_m);
        let _ = writeln!(
            csv,
            "{:.3},{:.5},{:.5},{:.4},{:.4},{:.4},{:+.4},{:.3e},{:.3e}",
            r.spin,
            r.r_plus_m,
            r.r_isco_m,
            r.alpha_left_m,
            r.alpha_right_m,
            width,
            shift,
            r.max_abs_h,
            r.max_abs_dly
        );
    }
    fs::write(path, csv).map_err(|e| format!("write '{}': {e}", path.display()))
}

fn main() -> Result<(), String> {
    let args: Vec<String> = env::args().skip(1).collect();
    let cfg_path = kerr_bh_model::default_config_path();
    let cfg = kerr_bh_model::load_config(&cfg_path)?;
    if let (Some(flag), Some(out)) = (args.first(), args.get(1))
        && flag == "--emit-shadow-csv"
    {
        write_shadow_csv(Path::new(out), cfg.mass)?;
        println!("Wrote Bardeen shadow sweep to {out}");
        return Ok(());
    }
    let s = kerr_bh_model::run_kerr_verification(&cfg)?;
    println!(
        "Verified {} (a*={:.3} r_+={:.4}M r_isco={:.4}M \
         shadow=[{:.3}, {:+.3}]M max_ulp={} red_bits=0x{:016x} sha256={})",
        s.study_id,
        s.shadow.spin,
        s.shadow.r_plus_m,
        s.shadow.r_isco_m,
        s.shadow.alpha_left_m,
        s.shadow.alpha_right_m,
        s.max_ulp_diff,
        s.red_bits,
        s.ppm_sha256
    );
    Ok(())
}
