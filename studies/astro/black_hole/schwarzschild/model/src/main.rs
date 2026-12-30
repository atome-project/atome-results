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
use std::process::ExitCode;

use atome_study_cli::{
    StudyError, StudyResult, finish_study_result, init_logging, parse_global_log_args,
};

// - main section                                                                     - //

fn write_oracle_csv(out_dir: &Path) -> StudyResult<()> {
    fs::create_dir_all(out_dir)
        .map_err(|e| StudyError::io(format!("mkdir '{}'", out_dir.display()), e))?;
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
    fs::write(&path, csv)
        .map_err(|e| StudyError::io(format!("write '{}'", path.display()), e))
}

fn print_help() {
    println!(
        "Usage: schwarzschild-bh-model [--emit-oracles <dir>] [--log-level <lvl>] \
         [--log-format text|json] [--quiet|-q] [--log-no-time]"
    );
}

fn run(args: &[String]) -> StudyResult<()> {
    match args {
        [flag, out_dir] if flag == "--emit-oracles" => {
            write_oracle_csv(Path::new(out_dir))?;
            println!("Wrote Schwarzschild shadow oracle CSV to {out_dir}");
            return Ok(());
        }
        [flag] if flag == "--emit-oracles" => {
            return Err(StudyError::Usage(
                "--emit-oracles requires a directory".to_owned(),
            ));
        }
        [flag, ..] => {
            return Err(StudyError::Usage(format!("unknown argument '{flag}'")));
        }
        [] => {}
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

fn main() -> ExitCode {
    let raw_args: Vec<String> = env::args().skip(1).collect();
    let (log_cfg, args) = match parse_global_log_args(&raw_args) {
        Ok(parsed) => parsed,
        Err(err) => return finish_study_result("schwarzschild-bh-model", Err(err)),
    };
    init_logging(&log_cfg);
    if args.iter().any(|a| a == "-h" || a == "--help") {
        print_help();
        return ExitCode::SUCCESS;
    }
    finish_study_result("schwarzschild-bh-model", run(&args))
}
