// SPDX-License-Identifier: MIT

//! External Superphénix 919-SA runner consuming `atome-sdk` with `features = ["sfr"]`.
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary reports loaded core summary"
)]

use atome_sdk::sfr::prelude::*;

// ------------------------------------------------------------------------------------ //
// - main section                                                                     - //
// ------------------------------------------------------------------------------------ //

fn main() -> Result<()> {
    let map_path = superphenix_model::default_core_map_path();
    let spec = superphenix_model::build_superphenix_core_spec(&map_path)?;
    let channels = spec.build_th_channels()?;
    println!(
        "Loaded {} ({} SAs, {} axial layers, {} TH channels)",
        spec.name,
        spec.core_map.assemblies.len(),
        spec.axial.nz(),
        channels.channels.len()
    );
    Ok(())
}
