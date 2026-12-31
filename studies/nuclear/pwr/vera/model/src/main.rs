// SPDX-License-Identifier: MIT

//! CASL `VERA` P1--P5 runner consuming `atome-sdk` (`pwr`).
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary prints study summary table"
)]

use std::process::ExitCode;

use atome_study_cli::{StudyError, StudyResult, run_study_cli};

// - main section                                                                     - //

const USAGE: &str = "Usage: vera-model [--log-level <lvl>] [--log-format text|json] \
[--quiet|-q] [--log-no-time]";

fn run(args: &[String]) -> StudyResult<()> {
    if let Some(flag) = args.first() {
        return Err(StudyError::Usage(format!("unknown argument '{flag}'")));
    }
    let s = vera_model::run_vera_study(&vera_model::default_config_path())
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    println!(
        "=== {} (PWR P4 3x3 Cluster + Xyz3dMesh + GET ADF) ===",
        s.name
    );
    println!("  Cells (3x3x4) : {}", s.n_cells);
    println!(
        "  k_eff (0 ppm) : {:.6}  (adj={:.6}, |dk|={:.3e} pcm)",
        s.keff_unborated, s.keff_adj, s.adj_mismatch_pcm
    );
    println!(
        "  Critical boron: {:.2} ppm  (target k={:.6}, worth={:.3} pcm/ppm)",
        s.critical_boron_ppm, s.target_keff, s.boron_worth_pcm_per_ppm
    );
    println!(
        "  WaterEos      : rho_in={:.2} kg/m^3  T_sat={:.2} K  subcool={:.2} K",
        s.inlet_water_density_kg_m3, s.margins.saturation_temp_k, s.margins.subcooling_k
    );
    println!(
        "  W-3 margins   : ok={}  DNBR={:.3} (margin {:+.3})  \
         clad={:+.1} K  fuel={:+.1} K",
        s.margins.all_within_limits,
        s.margins.dnbr,
        s.margins.dnbr_margin,
        s.margins.clad_margin_k,
        s.margins.fuel_margin_k
    );
    Ok(())
}

fn main() -> ExitCode {
    run_study_cli("vera-model", USAGE, run)
}
