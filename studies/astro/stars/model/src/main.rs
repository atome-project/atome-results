// SPDX-License-Identifier: MIT

//! Track E stars, compact objects, and transients study runner consuming
//! `atome-astro`.
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary reports Track E oracle summary"
)]

use std::path::Path;
use std::process::ExitCode;

use atome_study_cli::{StudyError, StudyResult, run_study_cli};

// - main section                                                                     - //

const USAGE: &str = "Usage: stars-model [--emit-oracles <dir>] [--log-level <lvl>] \
[--log-format text|json] [--quiet|-q] [--log-no-time]";

fn run(args: &[String]) -> StudyResult<()> {
    let emit_dir = match args {
        [] => None,
        [flag, out_dir] if flag == "--emit-oracles" => Some(out_dir.as_str()),
        [flag] if flag == "--emit-oracles" => {
            return Err(StudyError::Usage(
                "--emit-oracles requires a directory".to_owned(),
            ));
        }
        [flag, ..] => {
            return Err(StudyError::Usage(format!("unknown argument '{flag}'")));
        }
    };
    let cfg_path = stars_model::default_config_path();
    let cfg = stars_model::load_config(&cfg_path)?;
    let s = stars_model::run_stars_verification(&cfg)?;
    if let Some(out_dir) = emit_dir {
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

fn main() -> ExitCode {
    run_study_cli("stars-model", USAGE, run)
}
