// SPDX-License-Identifier: MIT

//! External Superphénix 919-SA runner consuming `atome-sdk` (`sfr`).
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary reports loaded core summary"
)]

use std::env;
use std::process::ExitCode;

use atome_study_cli::{
    StudyError, StudyResult, finish_study_result, init_logging, parse_global_log_args,
};

// - main section                                                                     - //

fn print_help() {
    println!(
        "Usage: superphenix-model [--log-level <lvl>] [--log-format text|json] \
         [--quiet|-q] [--log-no-time]"
    );
}

fn run(args: &[String]) -> StudyResult<()> {
    if let Some(flag) = args.first() {
        return Err(StudyError::Usage(format!("unknown argument '{flag}'")));
    }
    let map_path = superphenix_model::default_core_map_path();
    let spec = superphenix_model::build_superphenix_core_spec(&map_path)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let channels = spec
        .build_th_channels()
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    println!(
        "Loaded {} ({} SAs, {} axial layers, {} TH channels)",
        spec.name,
        spec.core_map.assemblies.len(),
        spec.axial.nz(),
        channels.channels.len()
    );
    Ok(())
}

fn main() -> ExitCode {
    let raw_args: Vec<String> = env::args().skip(1).collect();
    let (log_cfg, args) = match parse_global_log_args(&raw_args) {
        Ok(parsed) => parsed,
        Err(err) => return finish_study_result("superphenix-model", Err(err)),
    };
    init_logging(&log_cfg);
    if args.iter().any(|a| a == "-h" || a == "--help") {
        print_help();
        return ExitCode::SUCCESS;
    }
    finish_study_result("superphenix-model", run(&args))
}
