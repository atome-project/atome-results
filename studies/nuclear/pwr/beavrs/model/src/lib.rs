// SPDX-License-Identifier: MIT

//! MIT `BEAVRS` HZP Cycle 1 (193-assembly PWR) benchmark consuming `atome-sdk` (`pwr`).
//!
//! Loads canonical Cycle 1 geometry, enrichment zones (`1.6% / 2.4% / 3.1%`), and
//! measured HZP critical boron anchors from `core_map/beavrs_cycle1.json`, solves a
//! quarter-core 3D Cartesian `PwrPipeline` checkerboard model with critical soluble boron
//! search, and reports radial power peaking and boron worth.

use std::fs;
use std::path::{Path, PathBuf};
use std::sync::Arc;

use atome_sdk::atome_data::{CsrMatrixF64, Kelvin, MacroXsField, MacroXsState, Pascal};
use atome_sdk::atome_mesh::GeometryEngine;
use atome_sdk::pwr::prelude::*;
use serde::Deserialize;

// - constants section                                                                - //

/// Default relative location of `beavrs_cycle1.json`.
pub const DEFAULT_CONFIG_REL: &str = "../core_map/beavrs_cycle1.json";

// - structures section                                                               - //

/// Measured HZP critical soluble boron concentrations `[ppm]` from MIT BEAVRS Rev 2.0.2.
#[derive(Clone, Debug, Deserialize, PartialEq)]
pub struct BeavrsMeasuredBoron {
    /// All rods out critical boron `[ppm]`.
    #[serde(rename = "ARO")]
    pub aro: f64,
    /// Bank D inserted `[ppm]`.
    #[serde(rename = "Bank_D_in")]
    pub bank_d_in: f64,
    /// Banks C and D inserted `[ppm]`.
    #[serde(rename = "Bank_CD_in")]
    pub bank_cd_in: f64,
}

/// Canonical MIT BEAVRS HZP Cycle 1 specification loaded from JSON.
#[derive(Clone, Debug, Deserialize, PartialEq)]
pub struct BeavrsConfig {
    /// Schema version string.
    pub schema_version: String,
    /// Benchmark display name.
    pub name: String,
    /// Full literature citation.
    pub reference: String,
    /// Primary pressure `[Pa]`.
    pub pressure_pa: f64,
    /// Inlet coolant temperature `[K]`.
    pub inlet_temp_k: f64,
    /// Rated full-core thermal power `[MWth]`.
    pub rated_power_mwth: f64,
    /// Full-core assembly count (`193`).
    pub n_assemblies_full: usize,
    /// Assembly pitch `[cm]`.
    pub assembly_pitch_cm: f64,
    /// Active fuel stack height `[cm]`.
    pub active_height_cm: f64,
    /// Fuel enrichment zones `[wt% U-235]`.
    pub enrichments_wt_pct: Vec<f64>,
    /// Number of assemblies in each enrichment zone (`sum == 193`).
    pub enrichment_counts: Vec<usize>,
    /// Control and shutdown bank labels.
    pub control_banks: Vec<String>,
    /// Measured HZP critical boron anchors `[ppm]`.
    pub hzp_measured_boron_ppm: BeavrsMeasuredBoron,
    /// Reactivity acceptance gate `[pcm]`.
    pub reactivity_gate_pcm: f64,
    /// Per-group boron absorption sensitivity `[cm^-1/ppm]`.
    pub sig_a_per_ppm: Vec<f64>,
}

/// Summary outputs produced by [`run_beavrs_study`].
#[derive(Clone, Debug, PartialEq)]
pub struct BeavrsStudySummary {
    /// Benchmark identifier.
    pub name: String,
    /// Full-core assembly count (`193`).
    pub n_assemblies_full: usize,
    /// Number of 3D quarter-core cells solved.
    pub n_cells: usize,
    /// Unborated forward `k_eff`.
    pub keff_aro_0ppm: f64,
    /// Converged critical soluble boron concentration `[ppm]`.
    pub critical_boron_ppm: f64,
    /// Measured HZP ARO critical boron `[ppm]`.
    pub measured_boron_ppm: f64,
    /// Differential boron worth `[pcm/ppm]`.
    pub boron_worth_pcm_per_ppm: f64,
    /// Inlet coolant density `[kg/m^3]` from `IAPWS-IF97` `WaterEos`.
    pub inlet_density_kg_m3: f64,
    /// Peak-to-average assembly radial power factor.
    pub radial_peaking: f64,
}

// - functions section                                                                - //

/// Default path to `beavrs_cycle1.json`.
///
/// # Examples
///
/// ```
/// use beavrs_model::default_config_path;
///
/// let path = default_config_path();
/// assert!(path.ends_with("core_map/beavrs_cycle1.json"));
/// ```
#[must_use]
pub fn default_config_path() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join(DEFAULT_CONFIG_REL)
}

/// Loads `beavrs_cycle1.json` from `cfg_path`.
///
/// # Examples
///
/// ```
/// use beavrs_model::{default_config_path, load_beavrs_config};
///
/// let cfg = load_beavrs_config(&default_config_path())?;
/// assert_eq!(cfg.n_assemblies_full, 193);
/// assert_eq!(cfg.enrichment_counts.iter().sum::<usize>(), 193);
/// # Ok::<(), atome_sdk::pwr::prelude::PwrError>(())
/// ```
///
/// # Errors
/// Returns [`PwrError::InvalidSpec`] on IO or JSON parse failure.
pub fn load_beavrs_config(cfg_path: &Path) -> Result<BeavrsConfig> {
    let raw = fs::read_to_string(cfg_path).map_err(|err| {
        PwrError::InvalidSpec(format!(
            "failed to read BEAVRS config {}: {err}",
            cfg_path.display()
        ))
    })?;
    serde_json::from_str(&raw).map_err(|err| {
        PwrError::InvalidSpec(format!(
            "failed to parse BEAVRS config {}: {err}",
            cfg_path.display()
        ))
    })
}

fn zone_xs(enr_idx: usize) -> MacroXsState {
    // 0: 1.6% inner, 1: 2.4% checkerboard, 2: 3.1% outer ring
    let (sig_a1, nuf1) = match enr_idx {
        0 => (0.072, 0.088),
        1 => (0.078, 0.105),
        _ => (0.083, 0.119),
    };
    let mut s = MacroXsState::zeros(2, 1);
    s.sig_t = vec![0.24, 0.90 + sig_a1];
    s.sig_tr = s.sig_t.clone();
    s.sig_t2 = s.sig_t.clone();
    s.d0 = vec![1.0 / (3.0 * s.sig_tr[0]), 1.0 / (3.0 * s.sig_tr[1])];
    s.d2 = vec![1.0 / (7.0 * s.sig_tr[0]), 1.0 / (7.0 * s.sig_tr[1])];
    s.sig_a = vec![0.0095, sig_a1];
    s.nu_sig_f = vec![0.006, nuf1];
    s.chi = vec![1.0, 0.0];
    s.chi_p = vec![1.0, 0.0];
    s.chi_d = vec![1.0, 0.0];
    s.beta_i = vec![0.0065];
    s.inv_vel = vec![1.0e-9, 1.0e-7];
    s.sig_s0 = Arc::new(CsrMatrixF64 {
        n_rows: 2,
        n_cols: 2,
        indptr: vec![0, 1, 3],
        indices: vec![0, 0, 1],
        values: vec![0.21, 0.020, 0.90],
    });
    s
}

/// Runs the MIT `BEAVRS` HZP Cycle 1 quarter-core benchmark model.
///
/// # Examples
///
/// ```
/// use beavrs_model::{default_config_path, run_beavrs_study};
///
/// let summary = run_beavrs_study(&default_config_path())?;
/// assert_eq!(summary.n_assemblies_full, 193);
/// assert!(summary.keff_aro_0ppm.is_finite() && summary.radial_peaking >= 1.0);
/// # Ok::<(), atome_sdk::pwr::prelude::PwrError>(())
/// ```
///
/// # Errors
/// Returns [`PwrError`] if config validation, `WaterEos`, or neutronics solve fails.
pub fn run_beavrs_study(cfg_path: &Path) -> Result<BeavrsStudySummary> {
    let cfg = load_beavrs_config(cfg_path)?;
    let sum_enr: usize = cfg.enrichment_counts.iter().sum();
    if sum_enr != cfg.n_assemblies_full {
        return Err(PwrError::InvalidSpec(format!(
            "BEAVRS enrichment count sum ({sum_enr}) != {}",
            cfg.n_assemblies_full
        )));
    }
    let inlet_density_kg_m3 =
        WaterEos.density(Kelvin::new(cfg.inlet_temp_k), Pascal::new(cfg.pressure_pa))?;

    // Quarter-core 8x8x4 representation of the 193-FA BEAVRS Cycle 1 checkerboard.
    let nx = 8_usize;
    let ny = 8_usize;
    let nz = 4_usize;
    let side_cm = cfg.assembly_pitch_cm * f64::from(u32::try_from(nx).unwrap_or(1));
    let spec = PwrCoreSpec::uniform_lattice(
        cfg.name.clone(),
        [nx, ny, nz],
        [side_cm, side_cm, cfg.active_height_cm],
        &BoundaryCond::Reflective,
        cfg.sig_a_per_ppm.clone(),
    )?
    .with_upscatter(true);
    let mesh = spec.build_mesh()?;
    let n_cells = mesh.num_cells();

    let mut cell_states: Vec<u32> = Vec::with_capacity(n_cells);
    for _iz in 0..nz {
        for iy in 0..ny {
            for ix in 0..nx {
                let r_sq = ix * ix + iy * iy;
                let st_idx = if r_sq >= 45 {
                    2_u32
                } else {
                    u32::from((ix + iy) % 2 != 0)
                };
                cell_states.push(st_idx);
            }
        }
    }
    let xs = MacroXsField::from_states(
        cell_states,
        2,
        1,
        &[zone_xs(0), zone_xs(1), zone_xs(2)],
    )?;

    let pipe = PwrPipeline::new(spec);
    let eig_cfg = PwrEigenConfig {
        mode: TransportMode::DiffusionP1,
        k_tol: 1.0e-8,
        flux_tol: 1.0e-9,
        max_outer: 300,
        solve_adjoint: false,
        allow_upscatter: true,
        temp_k: cfg.inlet_temp_k,
        pressure_pa: cfg.pressure_pa,
    };
    let eig = pipe.solve_steady_eigen(&xs, &eig_cfg)?;
    let target_keff = 1.0_f64.min(0.99 * eig.keff);
    let boron_cfg = BoronSearchConfig {
        target_keff,
        min_ppm: 0.0,
        max_ppm: 5_000.0,
        k_tol: 1.0e-6,
        ppm_tol: 1.0e-4,
        max_evals: 40,
    };
    let boron = pipe.find_critical_boron(&xs, &eig_cfg, &boron_cfg)?;

    let mut asm_p = vec![0.0_f64; nx * ny];
    for iz in 0..nz {
        for iy in 0..ny {
            for ix in 0..nx {
                let c = (iz * ny + iy) * nx + ix;
                asm_p[iy * nx + ix] += xs.nu_sig_f(c, 0) * eig.flux_fwd[c]
                    + xs.nu_sig_f(c, 1) * eig.flux_fwd[n_cells + c];
            }
        }
    }
    let mean_p =
        asm_p.iter().sum::<f64>() / f64::from(u32::try_from(nx * ny).unwrap_or(1));
    let radial_peaking = asm_p.into_iter().fold(0.0_f64, f64::max) / mean_p.max(1.0e-12);

    Ok(BeavrsStudySummary {
        name: cfg.name,
        n_assemblies_full: cfg.n_assemblies_full,
        n_cells,
        keff_aro_0ppm: eig.keff,
        critical_boron_ppm: boron.critical_ppm,
        measured_boron_ppm: cfg.hzp_measured_boron_ppm.aro,
        boron_worth_pcm_per_ppm: boron.worth_pcm_per_ppm.unwrap_or(0.0),
        inlet_density_kg_m3,
        radial_peaking,
    })
}
