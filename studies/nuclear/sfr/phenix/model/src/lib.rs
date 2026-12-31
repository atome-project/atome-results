// SPDX-License-Identifier: MIT

//! Phénix `EOL` `IAEA-TECDOC-1703` natural-circulation & `ACLP` flowering study
//! consuming `atome-sdk` (`sfr`).
//!
//! Validates the 37-SA `phenix_eol.json` core map via [`load_sfr_core_map`], runs a `300 s`
//! natural-circulation transient via [`PlantLoopSolver`] (`< 1e-12` relative energy balance
//! error), and evaluates `ACLP`/`TLP` radial flowering and bowing contact mechanics via
//! [`evaluate_core_mechanics`].

use std::fs;
use std::path::{Path, PathBuf};
use std::time::Instant;

use atome_sdk::atome_th::{
    AssemblyBowInput, CoreMechanicsConfig, CoreMechanicsFeedback, CoreMechanicsState,
    N_PRIMARY_NODES, N_SECONDARY_NODES, PlantLoopConfig, PlantLoopSolver, PlantLoopState,
    evaluate_core_mechanics,
};
use atome_sdk::sfr::prelude::*;
use serde::Deserialize;

// - constants section                                                                - //

/// Default relative location of the canonical Phénix `EOL` core-map JSON.
pub const DEFAULT_CORE_MAP_REL: &str = "../core_map/phenix_eol.json";

// - structures section                                                               - //

/// `IAEA-TECDOC-1703` natural-circulation transient parameters embedded in `phenix_eol.json`.
#[derive(Clone, Debug, Deserialize, PartialEq)]
pub struct PhenixNatCircJson {
    /// Literature benchmark reference string.
    pub reference: String,
    /// Nominal rated core thermal power `[W]`.
    pub thermal_power_nom_w: f64,
    /// Post-scram fractional decay heat power.
    pub decay_power_frac: f64,
    /// Transient simulation duration `[s]`.
    pub duration_s: f64,
    /// Fixed backward-Euler step size `[s]`.
    pub dt_s: f64,
    /// Ultimate heat sink ambient temperature `[K]`.
    pub t_sink_amb_k: f64,
    /// Nominal primary sodium mass flow rate `[kg/s]`.
    pub mdot_primary_nom_kg_s: f64,
    /// Fixed secondary sodium mass flow rate `[kg/s]`.
    pub mdot_secondary_nom_kg_s: f64,
    /// Primary node fluid masses `[kg]`.
    pub primary_mass_kg: [f64; N_PRIMARY_NODES],
    /// Secondary node fluid masses `[kg]`.
    pub secondary_mass_kg: [f64; N_SECONDARY_NODES],
    /// Primary node elevation changes `[m]` (sum to `0.0`).
    pub primary_dz_m: [f64; N_PRIMARY_NODES],
    /// Primary sodium specific heat `[J/(kg*K)]`.
    pub cp_primary_j_kgk: f64,
    /// Secondary sodium specific heat `[J/(kg*K)]`.
    pub cp_secondary_j_kgk: f64,
    /// Reference sodium density `[kg/m^3]`.
    pub rho_ref_kg_m3: f64,
    /// Reference density temperature `[K]`.
    pub t_ref_k: f64,
    /// Volumetric thermal expansion coefficient `[K^-1]`.
    pub beta_k_inv: f64,
    /// IHX heat-transfer conductance `[W/K]`.
    pub ua_ihx_w_k: f64,
    /// Ultimate heat sink conductance `[W/K]`.
    pub ua_sink_w_k: f64,
    /// Nominal primary pump head `[Pa]`.
    pub dp_pump_nom_pa: f64,
    /// Primary pump flywheel coastdown time constant `[s]`.
    pub tau_pump_s: f64,
    /// Primary loop inertia `sum(L_i / A_i)` `[m^-1]`.
    pub inertia_l_over_a_m_inv: f64,
    /// Laminar loop resistance `[Pa*s/kg]`.
    pub k_laminar_pa_s_kg: f64,
    /// Quadratic loop resistance `[Pa*s^2/kg^2]`.
    pub k_quad_pa_s2_kg2: f64,
    /// Initial primary node temperatures `[K]`.
    pub initial_primary_t_k: [f64; N_PRIMARY_NODES],
    /// Initial secondary node temperatures `[K]`.
    pub initial_secondary_t_k: [f64; N_SECONDARY_NODES],
}

/// Phénix `ACLP` flowering and bowing parameters embedded in `phenix_eol.json`.
#[derive(Clone, Debug, Deserialize, PartialEq)]
pub struct PhenixAclpJson {
    /// Isothermal reference temperature `[K]`.
    pub t_ref_k: f64,
    /// Diagrid inlet sodium temperature `[K]`.
    pub t_inlet_k: f64,
    /// Upper-plenum outlet sodium temperature `[K]`.
    pub t_outlet_k: f64,
    /// Above-core load-pad elevation `[m]`.
    pub aclp_elevation_m: f64,
    /// Top load-pad elevation `[m]`.
    pub tlp_elevation_m: f64,
    /// Active core midplane elevation `[m]`.
    pub active_mid_elevation_m: f64,
    /// Initial radial clearance at ACLP `[m]`.
    pub aclp_initial_gap_m: f64,
    /// Initial radial clearance at TLP `[m]`.
    pub tlp_initial_gap_m: f64,
    /// Representative transverse duct temperature gradient `[K/m]`.
    pub radial_grad_k_per_m: f64,
    /// Trial tangential friction traction `[Pa]`.
    pub pad_trial_traction_pa: f64,
}

#[derive(Deserialize)]
struct PhenixSupplementJson {
    natural_circulation: PhenixNatCircJson,
    aclp_mechanics: PhenixAclpJson,
}

/// Summary outputs produced by the Phénix `EOL` natural-circulation and `ACLP` study.
#[derive(Clone, Debug, PartialEq)]
pub struct PhenixStudySummary {
    /// Validated core-map identifier.
    pub core_name: String,
    /// Number of hexagonal subassemblies in `phenix_eol.json`.
    pub n_assemblies: usize,
    /// Total simulated natural-circulation duration `[s]`.
    pub duration_s: f64,
    /// Wall-clock runtime `[s]`.
    pub wall_s: f64,
    /// Final natural-circulation primary sodium mass flow rate `[kg/s]`.
    pub final_mdot_kg_s: f64,
    /// Final buoyancy head `[Pa]`.
    pub final_buoyancy_head_pa: f64,
    /// Final residual pump head `[Pa]`.
    pub final_pump_head_pa: f64,
    /// Peak core sodium temperature during coastdown `[K]`.
    pub peak_core_t_k: f64,
    /// Maximum single-step relative energy balance error.
    pub max_step_energy_rel_err: f64,
    /// Final cumulative relative energy balance error.
    pub final_cum_energy_rel_err: f64,
    /// `ACLP` flowering, bowing, and CRDL reactivity feedback.
    pub aclp_feedback: CoreMechanicsFeedback,
}

// - functions section                                                                - //

/// Returns the expected path to the Phénix `EOL` core-map JSON relative to the crate root.
///
/// # Examples
///
/// ```
/// let path = phenix_model::expected_core_map_path();
/// assert_eq!(
///     path.file_name().and_then(|s| s.to_str()),
///     Some("phenix_eol.json")
/// );
/// ```
#[must_use]
pub fn expected_core_map_path() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join(DEFAULT_CORE_MAP_REL)
}

/// Loads the Phénix `EOL` core map from `map_path` when present.
///
/// # Errors
/// Returns an error if the JSON file exists but fails schema validation or decoding.
pub fn load_phenix_core_map(map_path: &Path) -> Result<Option<CoreMap>> {
    if !map_path.exists() {
        return Ok(None);
    }
    load_sfr_core_map(map_path).map(Some)
}

/// Runs the Phénix `EOL` `IAEA-TECDOC-1703` natural-circulation transient and `ACLP` check.
///
/// # Examples
///
/// ```
/// let s = phenix_model::run_phenix_study(&phenix_model::expected_core_map_path())?;
/// assert_eq!(s.n_assemblies, 37);
/// assert!(s.final_cum_energy_rel_err < 1.0e-12);
/// assert!(s.aclp_feedback.total_reactivity_pcm < 0.0);
/// # Ok::<(), Box<dyn std::error::Error>>(())
/// ```
///
/// # Errors
/// Returns [`SfrError`] if loading `phenix_eol.json`, loop integration, or core-mechanics
/// evaluation fails.
pub fn run_phenix_study(map_path: &Path) -> Result<PhenixStudySummary> {
    let core_map = load_sfr_core_map(map_path)?;
    let raw = fs::read_to_string(map_path).map_err(|err| {
        SfrError::InvalidSpec(format!(
            "failed to read Phenix JSON {}: {err}",
            map_path.display()
        ))
    })?;
    let supp: PhenixSupplementJson = serde_json::from_str(&raw).map_err(|err| {
        SfrError::InvalidSpec(format!(
            "failed to parse Phenix supplement JSON {}: {err}",
            map_path.display()
        ))
    })?;

    let nc = &supp.natural_circulation;
    let loop_cfg = PlantLoopConfig {
        primary_mass_kg: nc.primary_mass_kg,
        secondary_mass_kg: nc.secondary_mass_kg,
        primary_dz_m: nc.primary_dz_m,
        cp_primary_j_kgk: nc.cp_primary_j_kgk,
        cp_secondary_j_kgk: nc.cp_secondary_j_kgk,
        rho_ref_kg_m3: nc.rho_ref_kg_m3,
        t_ref_k: nc.t_ref_k,
        beta_k_inv: nc.beta_k_inv,
        ua_ihx_w_k: nc.ua_ihx_w_k,
        ua_sink_w_k: nc.ua_sink_w_k,
        dp_pump_nom_pa: nc.dp_pump_nom_pa,
        tau_pump_s: nc.tau_pump_s,
        inertia_l_over_a_m_inv: nc.inertia_l_over_a_m_inv,
        k_laminar_pa_s_kg: nc.k_laminar_pa_s_kg,
        k_quad_pa_s2_kg2: nc.k_quad_pa_s2_kg2,
        mdot_secondary_kg_s: nc.mdot_secondary_nom_kg_s,
    };
    let solver = PlantLoopSolver::try_new(loop_cfg.clone())?;
    let mut state = PlantLoopState::try_new(
        &loop_cfg,
        nc.initial_primary_t_k,
        nc.initial_secondary_t_k,
        nc.mdot_primary_nom_kg_s,
    )?;

    let t0 = Instant::now();
    let mut peak_core_t_k = state.primary_t_k[0];
    let mut max_step_energy_rel_err = 0.0_f64;
    let mut final_buoy = 0.0_f64;
    let mut final_pump = 0.0_f64;
    let mut final_cum_err = 0.0_f64;

    // Integrate the coupled 7-node primary/secondary backward-Euler loop across 300 s of coastdown,
    // verifying single-step and cumulative energy balance telescoping (< 1e-12 relative error).
    while state.time_s + 0.5 * nc.dt_s < nc.duration_s {
        let q_core_w = nc.thermal_power_nom_w * nc.decay_power_frac;
        let out = solver.step(&state, q_core_w, nc.t_sink_amb_k, false, nc.dt_s)?;
        state = out.state;
        peak_core_t_k = peak_core_t_k.max(state.primary_t_k[0]);
        max_step_energy_rel_err = max_step_energy_rel_err.max(out.step_energy_rel_error);
        final_buoy = out.dp_buoyancy_pa;
        final_pump = out.dp_pump_pa;
        final_cum_err = out.cumulative_energy_rel_error;
    }
    let wall_s = t0.elapsed().as_secs_f64();

    let aclp = &supp.aclp_mechanics;
    let mech_cfg = CoreMechanicsConfig {
        t_ref_k: aclp.t_ref_k,
        l_active_mid_m: aclp.active_mid_elevation_m,
        l_aclp_m: aclp.aclp_elevation_m,
        l_tlp_m: aclp.tlp_elevation_m,
        ..CoreMechanicsConfig::sfr_reference()
    };
    let mut assemblies = Vec::with_capacity(6);
    for idx in 0..6_usize {
        let angle =
            std::f64::consts::FRAC_PI_3 * f64::from(u8::try_from(idx).unwrap_or(0));
        let c = angle.cos();
        let s = angle.sin();
        assemblies.push(AssemblyBowInput {
            assembly_id: idx,
            radial_pos_m: [0.55 * c, 0.55 * s],
            delta_t_grad_k_per_m: [
                aclp.radial_grad_k_per_m * c,
                aclp.radial_grad_k_per_m * s,
            ],
            aclp_initial_gap_m: aclp.aclp_initial_gap_m,
            tlp_initial_gap_m: aclp.tlp_initial_gap_m,
            pad_trial_traction_pa: [
                aclp.pad_trial_traction_pa * c,
                aclp.pad_trial_traction_pa * s,
            ],
        });
    }
    let aclp_feedback = evaluate_core_mechanics(
        &mech_cfg,
        &CoreMechanicsState {
            t_inlet_k: aclp.t_inlet_k,
            t_outlet_k: aclp.t_outlet_k,
            assemblies,
        },
    )?;

    Ok(PhenixStudySummary {
        core_name: core_map.name,
        n_assemblies: core_map.assemblies.len(),
        duration_s: state.time_s,
        wall_s,
        final_mdot_kg_s: state.mdot_primary_kg_s,
        final_buoyancy_head_pa: final_buoy,
        final_pump_head_pa: final_pump,
        peak_core_t_k,
        max_step_energy_rel_err,
        final_cum_energy_rel_err: final_cum_err,
        aclp_feedback,
    })
}

// - tests section                                                                    - //

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn phenix_eol_natcirc_and_aclp_flowering_pass() -> Result<()> {
        let s = run_phenix_study(&expected_core_map_path())?;
        assert_eq!(s.n_assemblies, 37);
        assert!((s.duration_s - 300.0).abs() < 1.0e-9);
        assert!(s.max_step_energy_rel_err < 1.0e-12);
        assert!(s.final_cum_energy_rel_err < 1.0e-12);
        assert!(s.final_mdot_kg_s > 0.0);
        assert!(s.final_buoyancy_head_pa > s.final_pump_head_pa);
        assert!(s.aclp_feedback.diagrid_radial_strain > 0.0);
        assert!(s.aclp_feedback.total_reactivity_pcm < 0.0);
        Ok(())
    }
}
