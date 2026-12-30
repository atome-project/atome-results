// SPDX-License-Identifier: MIT

//! MIT `BEAVRS` HZP Cycle 1 runner consuming `atome-sdk` (`pwr`).
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary prints study summary table"
)]

use std::env;
use std::process::ExitCode;

use atome_study_cli::{
    StudyError, StudyResult, finish_study_result, init_logging, parse_global_log_args,
};

// - main section                                                                     - //

fn print_help() {
    println!(
        "Usage: beavrs-model [--log-level <lvl>] [--log-format text|json] \
         [--quiet|-q] [--log-no-time]"
    );
}

fn run(args: &[String]) -> StudyResult<()> {
    if let Some(flag) = args.first() {
        return Err(StudyError::Usage(format!("unknown argument '{flag}'")));
    }
    let s = beavrs_model::run_beavrs_study(&beavrs_model::default_config_path())
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    println!(
        "=== {} ({}-FA PWR, {} quarter-core cells) ===",
        s.name, s.n_assemblies_full, s.n_cells
    );
    println!("  k_eff (0 ppm) : {:.6}", s.keff_aro_0ppm);
    println!(
        "  Critical boron: {:.2} ppm  (measured ARO={:.1} ppm, worth={:.3} pcm/ppm)",
        s.critical_boron_ppm, s.measured_boron_ppm, s.boron_worth_pcm_per_ppm
    );
    println!(
        "  WaterEos      : rho_in={:.2} kg/m^3  radial_peaking={:.4}",
        s.inlet_density_kg_m3, s.radial_peaking
    );
    Ok(())
}

fn main() -> ExitCode {
    let raw_args: Vec<String> = env::args().skip(1).collect();
    let (log_cfg, args) = match parse_global_log_args(&raw_args) {
        Ok(parsed) => parsed,
        Err(err) => return finish_study_result("beavrs-model", Err(err)),
    };
    init_logging(&log_cfg);
    if args.iter().any(|a| a == "-h" || a == "--help") {
        print_help();
        return ExitCode::SUCCESS;
    }
    finish_study_result("beavrs-model", run(&args))
}
