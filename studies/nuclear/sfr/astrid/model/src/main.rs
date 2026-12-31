// SPDX-License-Identifier: MIT

//! ASTRID `CFV` low-void SFR study runner consuming `atome-sdk` (`sfr`).
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary prints study summary table"
)]

use std::process::ExitCode;

use atome_study_cli::{StudyError, StudyResult, run_study_cli};

// - main section                                                                     - //

const USAGE: &str = "Usage: astrid-model [--log-level <lvl>] [--log-format text|json] \
[--quiet|-q] [--log-no-time]";

fn run(args: &[String]) -> StudyResult<()> {
    if let Some(flag) = args.first() {
        return Err(StudyError::Usage(format!("unknown argument '{flag}'")));
    }
    let map_path = astrid_model::expected_core_map_path();
    let s = astrid_model::run_astrid_study(&map_path)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    println!("=== {} (CFV Low-Void SFR) ===", s.core_name);
    println!(
        "  Geometry      : {} SAs x {} axial layers = {} cells ({} TH channels)",
        s.n_assemblies, s.n_axial_layers, s.n_cells_3d, s.n_th_channels
    );
    println!("  k_eff nominal : {:.6}", s.keff_nominal);
    println!(
        "  Na plenum void: k_eff={:.6}  (drho = {:+.1} pcm)",
        s.keff_na_voided, s.na_plenum_void_pcm
    );
    println!(
        "  Doppler heated: k_eff={:.6}  (drho = {:+.1} pcm)",
        s.keff_doppler_hot, s.doppler_shift_pcm
    );
    println!(
        "  CSD inserted  : k_eff={:.6}  (worth = {:+.1} pcm)",
        s.keff_csd_inserted, s.csd_worth_pcm
    );
    println!(
        "  Safety margins: ok={}  boil={:+.1} K  clad={:+.1} K  fuel={:+.1} K",
        s.safety_margins.all_within_limits,
        s.safety_margins.boiling_margin_k,
        s.safety_margins.clad_margin_k,
        s.safety_margins.fuel_margin_k
    );
    println!(
        "  APOLLO3 gates : nom<={:.0} pcm  void<={:.0} pcm  \
         worth<={:.0} pcm ({:.1}%)  CR<={:.1}%  Dop<={:.0}%/{:.0}%",
        s.gates.nominal_keff_pcm,
        s.gates.voided_keff_pcm,
        s.gates.void_worth_abs_pcm,
        s.gates.void_worth_rel_pct,
        s.gates.rod_worth_pct,
        s.gates.doppler_fissile_pct,
        s.gates.doppler_fertile_pct
    );
    Ok(())
}

fn main() -> ExitCode {
    run_study_cli("astrid-model", USAGE, run)
}
