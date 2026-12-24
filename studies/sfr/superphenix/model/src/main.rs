// SPDX-License-Identifier: MIT

//! External Superphénix 919-SA runner consuming `atome-sdk` with `features = ["sfr"]`.
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary reports loaded core summary"
)]

use std::path::Path;

use atome_sdk::sfr::prelude::*;

// ------------------------------------------------------------------------------------ //
// - main section                                                                     - //
// ------------------------------------------------------------------------------------ //

fn main() -> Result<()> {
    let map_path =
        Path::new(env!("CARGO_MANIFEST_DIR")).join("../core_map/superphenix_919.json");
    let core_map = load_sfr_core_map(&map_path)?;
    let pitch_cm = core_map.pitch_cold_cm;
    let axial = AxialStackSpec::from_segments(&[
        AxialSegmentSpec {
            n_layers: 1,
            thickness_cm: 20.0,
            region_id: "lower_plenum".to_string(),
            is_active: false,
        },
        AxialSegmentSpec {
            n_layers: 1,
            thickness_cm: 30.0,
            region_id: "lower_blanket".to_string(),
            is_active: false,
        },
        AxialSegmentSpec {
            n_layers: 4,
            thickness_cm: 100.0,
            region_id: "ic_mox".to_string(),
            is_active: true,
        },
        AxialSegmentSpec {
            n_layers: 1,
            thickness_cm: 30.0,
            region_id: "upper_blanket".to_string(),
            is_active: false,
        },
        AxialSegmentSpec {
            n_layers: 1,
            thickness_cm: 20.0,
            region_id: "upper_plenum".to_string(),
            is_active: false,
        },
    ])?;
    let fissile_b = BundleGeometry::hex_271_pin_fissile();
    let blanket_b = BundleGeometry::hex_91_pin_blanket();
    let mox_mesh = PinGeometry::sfr_mox_pin(4, 2);
    let rb_mesh = PinGeometry::sfr_blanket_pin(4, 2);
    let th = SfrThClosureSpec {
        orifice: OrificeSchedule::try_new(
            vec![
                10.0, 16.5, 13.5, 38.0, 280.0, 660.0, 3_400.0, 1_800.0, 3_000.0, 7_500.0,
                3_500.0,
            ],
            7_500.0,
        )?,
        zones: CoreZoneChannelMap {
            inner_core_mox: ZoneChannelSpec::FuelPin {
                bundle: Box::new(fissile_b),
                pin_mesh: mox_mesh,
                fuel: MoxFuelSpec::oxide_sfr_inner(),
                clad: Clad316TiSpec::default(),
                gap: Box::new(GapModel::default()),
                nusselt: NusseltModel::SchadModified,
            },
            outer_core_mox: ZoneChannelSpec::FuelPin {
                bundle: Box::new(fissile_b),
                pin_mesh: mox_mesh,
                fuel: MoxFuelSpec {
                    pu_frac_y: 0.19,
                    ..MoxFuelSpec::oxide_sfr_inner()
                },
                clad: Clad316TiSpec::default(),
                gap: Box::new(GapModel::default()),
                nusselt: NusseltModel::SchadModified,
            },
            radial_blanket: ZoneChannelSpec::FuelPin {
                bundle: Box::new(blanket_b),
                pin_mesh: rb_mesh,
                fuel: MoxFuelSpec::oxide_sfr_blanket(),
                clad: Clad316TiSpec::default(),
                gap: Box::new(GapModel::default()),
                nusselt: NusseltModel::ConstantH(8.5e4),
            },
            main_control_rod: ZoneChannelSpec::Bypass { bundle: blanket_b },
            backup_shutdown: ZoneChannelSpec::Bypass { bundle: blanket_b },
            steel_diluent: ZoneChannelSpec::Bypass { bundle: blanket_b },
            neutron_guide: ZoneChannelSpec::Bypass { bundle: blanket_b },
            steel_reflector: ZoneChannelSpec::Bypass { bundle: blanket_b },
        },
        model_cfg: ThModelConfig::default(),
        feedback: ThermalExpansionParams::sfr_free_flowering(),
        boiling_margin_k: 10.0,
    };
    let spec = SfrCoreSpec::try_new(
        "Superphenix919",
        core_map,
        axial,
        Vec::new(),
        th,
        HexSubdivision::Hex1,
        pitch_cm,
        BoundaryCond::Vacuum,
        BoundaryCond::Vacuum,
    )?;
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
