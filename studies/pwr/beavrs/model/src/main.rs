// SPDX-License-Identifier: MIT

//! MIT `BEAVRS` HZP Cycle 1 runner consuming `atome-sdk` with `features = ["pwr"]`.
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary prints study summary table"
)]

use atome_sdk::pwr::prelude::*;

// - main section                                                                     - //

fn main() -> Result<()> {
    let s = beavrs_model::run_beavrs_study(&beavrs_model::default_config_path())?;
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
