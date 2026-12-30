// SPDX-License-Identifier: MIT

//! EBR-II `SHRT-17` & `SHRT-45R` runner consuming `atome-sdk` (`sfr`).
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary prints transient comparison table"
)]

use std::env;
use std::process::ExitCode;

use atome_study_cli::{
    StudyError, StudyResult, finish_study_result, init_logging, parse_global_log_args,
};

// - main section                                                                     - //

fn print_help() {
    println!(
        "Usage: ebr2-model [--log-level <lvl>] [--log-format text|json] \
         [--quiet|-q] [--log-no-time]"
    );
}

fn run(args: &[String]) -> StudyResult<()> {
    if let Some(flag) = args.first() {
        return Err(StudyError::Usage(format!("unknown argument '{flag}'")));
    }
    let s = ebr2_model::run_ebr2_study(&ebr2_model::default_config_path())
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    println!("=== {} (Loss-of-Flow & Core-Mechanics Study) ===", s.name);
    for sc in [&s.shrt_17, &s.shrt_45r] {
        println!("  [{}]", sc.label);
        println!(
            "    Runtime    : {:.1} s sim in {:.4} s wall ({:.0}x real-time)",
            sc.duration_s, sc.wall_s, sc.realtime_speedup
        );
        println!(
            "    Peak core T: {:.2} K  | final mdot: {:.2} kg/s  \
             (buoy={:.1} Pa > pump={:.1} Pa)",
            sc.peak_core_t_k,
            sc.final_mdot_kg_s,
            sc.final_buoyancy_head_pa,
            sc.final_pump_head_pa
        );
        println!(
            "    Energy err : step={:.3e}  cum={:.3e}  (gate < 1e-12)",
            sc.max_step_energy_rel_err, sc.final_cum_energy_rel_err
        );
        println!(
            "    Mechanics  : radial={:+.2} pcm  CRDL={:+.2} pcm  \
             total={:+.2} pcm  ACLP_max={:.2e} Pa",
            sc.mechanics_feedback.radial_reactivity_pcm,
            sc.mechanics_feedback.crdl_reactivity_pcm,
            sc.mechanics_feedback.total_reactivity_pcm,
            sc.mechanics_feedback.max_aclp_pressure_pa
        );
    }
    Ok(())
}

fn main() -> ExitCode {
    let raw_args: Vec<String> = env::args().skip(1).collect();
    let (log_cfg, args) = match parse_global_log_args(&raw_args) {
        Ok(parsed) => parsed,
        Err(err) => return finish_study_result("ebr2-model", Err(err)),
    };
    init_logging(&log_cfg);
    if args.iter().any(|a| a == "-h" || a == "--help") {
        print_help();
        return ExitCode::SUCCESS;
    }
    finish_study_result("ebr2-model", run(&args))
}
