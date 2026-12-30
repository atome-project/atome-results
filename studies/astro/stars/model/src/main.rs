// SPDX-License-Identifier: MIT

//! Track E stars, compact objects, and transients study runner consuming
//! `atome-astro`.
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary reports Track E oracle summary"
)]

use std::env;
use std::path::Path;

// - main section                                                                     - //

fn main() -> Result<(), String> {
    let args: Vec<String> = env::args().skip(1).collect();
    let cfg_path = stars_model::default_config_path();
    let cfg = stars_model::load_config(&cfg_path)?;
    let s = stars_model::run_stars_verification(&cfg)?;
    if let (Some(flag), Some(out_dir)) = (args.first(), args.get(1))
        && flag == "--emit-oracles"
    {
        stars_model::emit_stars_oracle_csvs(Path::new(out_dir), &s)?;
        println!("Wrote Track E oracle CSVs and manifest to {out_dir}");
        return Ok(());
    }
    println!(
        "Verified {} (SLy4 M_max={:.4}M_sun R_1.4={:.3}km | NICER wf={:.4}% | \
         NL max_rms={:.5} | W7 t_peak={:.2}d | CRAM rp_rel={:.2e})",
        s.study_id,
        s.sly4_m_max,
        s.sly4_r_14_km,
        s.nicer_wf_max_pct,
        s.neckel_max_rms,
        s.sn_t_peak_days,
        s.cram_rp_rel
    );
    Ok(())
}
