// SPDX-License-Identifier: MIT

//! Phénix `EOL` `IAEA-TECDOC-1703` natural-circulation & `ACLP` runner consuming
//! `atome-sdk` (`sfr`).
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary prints Phénix EOL study summary"
)]

use std::process::ExitCode;

use atome_study_cli::{StudyError, StudyResult, run_study_cli};

// - main section                                                                     - //

const USAGE: &str = "Usage: phenix-model [--log-level <lvl>] [--log-format text|json] \
[--quiet|-q] [--log-no-time]";

fn run(args: &[String]) -> StudyResult<()> {
    if let Some(flag) = args.first() {
        return Err(StudyError::Usage(format!("unknown argument '{flag}'")));
    }
    let s = phenix_model::run_phenix_study(&phenix_model::expected_core_map_path())
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    println!(
        "=== {} (IAEA-TECDOC-1703 & ACLP Flowering) ===",
        s.core_name
    );
    println!("  Core map      : {} SAs", s.n_assemblies);
    println!(
        "  Nat. circ.    : {:.1} s sim in {:.4} s wall | peak T_core={:.2} K",
        s.duration_s, s.wall_s, s.peak_core_t_k
    );
    println!(
        "  Final flow    : {:.2} kg/s  (buoy={:.1} Pa > pump={:.1} Pa)",
        s.final_mdot_kg_s, s.final_buoyancy_head_pa, s.final_pump_head_pa
    );
    println!(
        "  Energy balance: step={:.3e}  cum={:.3e}  (gate < 1e-12)",
        s.max_step_energy_rel_err, s.final_cum_energy_rel_err
    );
    println!(
        "  ACLP feedback : strain={:.3e}  radial={:+.2} pcm  \
         CRDL={:+.2} pcm  total={:+.2} pcm",
        s.aclp_feedback.effective_radial_strain,
        s.aclp_feedback.radial_reactivity_pcm,
        s.aclp_feedback.crdl_reactivity_pcm,
        s.aclp_feedback.total_reactivity_pcm
    );
    Ok(())
}

fn main() -> ExitCode {
    run_study_cli("phenix-model", USAGE, run)
}
