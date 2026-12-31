// SPDX-License-Identifier: MIT

//! ORNL `MSRE` `FLiBe` runner consuming `atome-sdk` (`msr`).
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary prints MSRE study summary"
)]

use std::process::ExitCode;

use atome_study_cli::{StudyError, StudyResult, run_study_cli};

// - main section                                                                     - //

const USAGE: &str = "Usage: msre-model [--log-level <lvl>] [--log-format text|json] \
[--quiet|-q] [--log-no-time]";

fn run(args: &[String]) -> StudyResult<()> {
    if let Some(flag) = args.first() {
        return Err(StudyError::Usage(format!("unknown argument '{flag}'")));
    }
    let s = msre_model::run_msre_study(&msre_model::default_config_path())
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    println!("=== {} (Graphite-Moderated FLiBe MSR) ===", s.name);
    println!("  RZ mesh cells : {}", s.n_cells);
    println!(
        "  k_eff nominal : {:.6}  (adj={:.6}, |dk|={:.3e} pcm)",
        s.keff_nominal, s.keff_adj, s.adj_mismatch_pcm
    );
    println!(
        "  Temp coeff    : {:.3} pcm/K  (k_hot +50 K = {:.6})",
        s.temp_coeff_pcm_per_k, s.keff_hot
    );
    println!(
        "  Precursor drift: static={:.1} pcm  circ={:.1} pcm  \
         loss={:.1} pcm  (ret={:.1}%)",
        s.beta_static_pcm,
        s.beta_circulating_pcm,
        s.beta_loss_pcm,
        s.beta_retention_fraction * 100.0
    );
    println!(
        "  FLiBe EOS     : rho={:.1} kg/m^3  k={:.3} W/(m*K)  T_boil={:.1} K",
        s.flibe_density_kg_m3, s.flibe_conductivity_w_mk, s.flibe_boiling_k
    );
    println!(
        "  Safety margins: ok={}  freeze={:+.1} K  boil={:+.1} K  vessel={:+.1} K",
        s.safety_margins.all_within_limits,
        s.safety_margins.freeze_margin_k,
        s.safety_margins.boiling_margin_k,
        s.safety_margins.vessel_margin_k
    );
    Ok(())
}

fn main() -> ExitCode {
    run_study_cli("msre-model", USAGE, run)
}
