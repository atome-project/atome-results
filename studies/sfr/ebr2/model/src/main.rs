// SPDX-License-Identifier: MIT

//! EBR-II `SHRT-17` & `SHRT-45R` runner consuming `atome-sdk` with `features = ["sfr"]`.
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary prints transient comparison table"
)]

use atome_sdk::sfr::prelude::*;

// - main section                                                                     - //

fn main() -> Result<()> {
    let s = ebr2_model::run_ebr2_study(&ebr2_model::default_config_path())?;
    println!("=== {} (Loss-of-Flow & Core-Mechanics Study) ===", s.name);
    for sc in [&s.shrt_17, &s.shrt_45r] {
        println!("  [{}]", sc.label);
        println!(
            "    Runtime    : {:.1} s sim in {:.4} s wall ({:.0}x real-time)",
            sc.duration_s, sc.wall_s, sc.realtime_speedup
        );
        println!(
            "    Peak core T: {:.2} K  | final mdot: {:.2} kg/s  (buoy={:.1} Pa > pump={:.1} Pa)",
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
            "    Mechanics  : radial={:+.2} pcm  CRDL={:+.2} pcm  total={:+.2} pcm  ACLP_max={:.2e} Pa",
            sc.mechanics_feedback.radial_reactivity_pcm,
            sc.mechanics_feedback.crdl_reactivity_pcm,
            sc.mechanics_feedback.total_reactivity_pcm,
            sc.mechanics_feedback.max_aclp_pressure_pa
        );
    }
    Ok(())
}
