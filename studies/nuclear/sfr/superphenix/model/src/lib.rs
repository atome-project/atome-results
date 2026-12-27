// SPDX-License-Identifier: MIT

//! External Superphénix 919-SA core specification consuming `atome-sdk` (`sfr`).
//!
//! Loads the canonical 919-assembly `CMP` hexagonal map (`core_map/superphenix_919.json`),
//! configures the 5-segment axial stack (`lower_plenum`, `lower_blanket`, active `ic_mox`,
//! `upper_blanket`, `upper_plenum`), and binds the 11-zone sodium orificing schedule and
//! fuel/blanket/bypass thermal-hydraulic closures via [`SfrCoreSpec`].

use std::path::{Path, PathBuf};

use atome_sdk::sfr::prelude::*;

// - constants section                                                                - //

/// Default relative location of the canonical Superphénix 919-SA CMP core-map JSON.
pub const DEFAULT_CORE_MAP_REL: &str = "../core_map/superphenix_919.json";

// - functions section                                                                - //

/// Returns the default path to `superphenix_919.json` relative to the crate root.
///
/// # Examples
///
/// ```
/// let p = superphenix_model::default_core_map_path();
/// assert_eq!(p.file_name().and_then(|s| s.to_str()), Some("superphenix_919.json"));
/// assert!(p.exists());
/// ```
#[must_use]
pub fn default_core_map_path() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join(DEFAULT_CORE_MAP_REL)
}

/// Builds the Superphénix 919-SA [`SfrCoreSpec`] from the core-map JSON at `map_path`.
///
/// # Examples
///
/// ```
/// let spec = superphenix_model::build_superphenix_core_spec(
///     &superphenix_model::default_core_map_path(),
/// )
/// .expect("Superphenix-919 core spec");
/// assert_eq!(spec.core_map.assemblies.len(), 919);
/// assert_eq!(spec.axial.nz(), 8);
/// ```
///
/// # Errors
/// Returns an error if loading the core map or validating the axial/TH/core spec fails.
pub fn build_superphenix_core_spec(map_path: &Path) -> Result<SfrCoreSpec> {
    let core_map = load_sfr_core_map(map_path)?;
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
    SfrCoreSpec::try_new(
        "Superphenix919",
        core_map,
        axial,
        Vec::new(),
        th,
        HexSubdivision::Hex1,
        pitch_cm,
        BoundaryCond::Vacuum,
        BoundaryCond::Vacuum,
    )
}
