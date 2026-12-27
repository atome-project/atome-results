// SPDX-License-Identifier: MIT

//! EBR-II `SHRT-17` & `SHRT-45R` loss-of-flow transient study consuming `atome-sdk` (`sfr`).
//!
//! Loads canonical plant-loop and core-mechanics parameters from `core_map/ebr2_shrt.json`,
//! executes both `SHRT-17` (protected LOF) and `SHRT-45R` (unprotected ULOF) for `300 s`
//! using [`PlantLoopSolver`], verifies faster-than-real-time execution, `< 1e-12` relative
//! energy balance conservation, natural circulation establishment, and passive radial
//! flowering/bowing reactivity feedback via [`evaluate_core_mechanics`].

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

/// Default relative location of the canonical EBR-II `SHRT-17` / `SHRT-45R` JSON config.
pub const DEFAULT_CONFIG_REL: &str = "../core_map/ebr2_shrt.json";

// - structures section                                                               - //

/// Primary and secondary plant-loop configuration fields loaded from `ebr2_shrt.json`.
#[derive(Clone, Debug, Deserialize, PartialEq)]
pub struct Ebr2PlantLoopJson {
    /// Primary node fluid masses `[kg]`.
    pub primary_mass_kg: [f64; N_PRIMARY_NODES],
    /// Secondary node fluid masses `[kg]`.
    pub secondary_mass_kg: [f64; N_SECONDARY_NODES],
    /// Primary elevation changes `[m]` (must sum to `0.0`).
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
    /// IHX conductance `[W/K]`.
    pub ua_ihx_w_k: f64,
    /// Ultimate heat sink conductance `[W/K]`.
    pub ua_sink_w_k: f64,
    /// Nominal primary pump head `[Pa]`.
    pub dp_pump_nom_pa: f64,
    /// Pump coastdown halving time `[s]`.
    pub tau_pump_s: f64,
    /// Primary loop inertia `sum(L_i / A_i)` `[m^-1]`.
    pub inertia_l_over_a_m_inv: f64,
    /// Laminar loop resistance `[Pa*s/kg]`.
    pub k_laminar_pa_s_kg: f64,
    /// Quadratic loop resistance `[Pa*s^2/kg^2]`.
    pub k_quad_pa_s2_kg2: f64,
    /// Nominal primary mass flow rate `[kg/s]`.
    pub mdot_primary_nom_kg_s: f64,
    /// Fixed secondary mass flow rate `[kg/s]`.
    pub mdot_secondary_kg_s: f64,
    /// Initial primary node temperatures `[K]`.
    pub initial_primary_t_k: [f64; N_PRIMARY_NODES],
    /// Initial secondary node temperatures `[K]`.
    pub initial_secondary_t_k: [f64; N_SECONDARY_NODES],
}

/// Scenario definition for either `SHRT-17` or `SHRT-45R`.
#[derive(Clone, Debug, Deserialize, PartialEq)]
pub struct Ebr2ScenarioJson {
    /// Human-readable scenario name.
    pub label: String,
    /// Initial rated thermal power `[W]`.
    pub thermal_power_nom_w: f64,
    /// `true` for protected scram (`SHRT-17`), `false` for unprotected ULOF (`SHRT-45R`).
    pub scram_active: bool,
    /// Asymptotic fractional power `[0, 1]` reached during the transient.
    pub decay_heat_asymp_frac: f64,
    /// Exponential power reduction time constant `[s]`.
    pub power_decay_tau_s: f64,
    /// Reference benchmark outlet temperature estimate `[K]`.
    pub peak_outlet_temp_k_est: f64,
}

/// Both EBR-II `SHRT` benchmark scenarios bundled together.
#[derive(Clone, Debug, Deserialize, PartialEq)]
pub struct Ebr2ScenariosJson {
    /// Protected loss-of-flow transient (`SHRT-17`).
    pub shrt_17: Ebr2ScenarioJson,
    /// Unprotected loss-of-flow transient (`SHRT-45R`).
    pub shrt_45r: Ebr2ScenarioJson,
}

/// Core-mechanics parameters for EBR-II radial flowering and bowing feedback.
#[derive(Clone, Debug, Deserialize, PartialEq)]
pub struct Ebr2MechanicsJson {
    /// Isothermal reference temperature `[K]`.
    pub t_ref_k: f64,
    /// Diagrid expansion coefficient `[K^-1]`.
    pub alpha_diagrid_k_inv: f64,
    /// Wrapper-duct expansion coefficient `[K^-1]`.
    pub alpha_duct_k_inv: f64,
    /// CRDL expansion coefficient `[K^-1]`.
    pub alpha_crdl_k_inv: f64,
    /// Vessel expansion coefficient `[K^-1]`.
    pub alpha_vessel_k_inv: f64,
    /// Active core midplane height `[m]`.
    pub l_active_mid_m: f64,
    /// Above-core load-pad height `[m]`.
    pub l_aclp_m: f64,
    /// Top load-pad height `[m]`.
    pub l_tlp_m: f64,
    /// CRDL expansion length `[m]`.
    pub l_crdl_m: f64,
    /// Vessel expansion length `[m]`.
    pub l_vessel_m: f64,
    /// Radial expansion reactivity coefficient `[pcm / unit strain]`.
    pub radial_reactivity_coeff_pcm: f64,
    /// CRDL insertion reactivity coefficient `[pcm / cm]`.
    pub crdl_reactivity_coeff_pcm_per_cm: f64,
    /// Initial radial ACLP clearance `[m]`.
    pub aclp_initial_gap_m: f64,
    /// Initial radial TLP clearance `[m]`.
    pub tlp_initial_gap_m: f64,
    /// Representative transverse duct temperature gradient `[K/m]`.
    pub radial_grad_k_per_m: f64,
    /// Trial tangential friction traction `[Pa]`.
    pub pad_trial_traction_pa: f64,
}

/// Full EBR-II `SHRT-17` & `SHRT-45R` configuration loaded from JSON.
#[derive(Clone, Debug, Deserialize, PartialEq)]
pub struct Ebr2BenchmarkConfig {
    /// Schema version string.
    pub schema_version: String,
    /// Benchmark identifier.
    pub name: String,
    /// Primary literature reference.
    pub reference: String,
    /// Transient simulation duration `[s]`.
    pub duration_s: f64,
    /// Fixed backward-Euler step size `[s]`.
    pub dt_s: f64,
    /// Ultimate heat sink ambient temperature `[K]`.
    pub t_sink_amb_k: f64,
    /// Coupled primary/secondary plant-loop parameters.
    pub plant_loop: Ebr2PlantLoopJson,
    /// `SHRT-17` and `SHRT-45R` scenario definitions.
    pub scenarios: Ebr2ScenariosJson,
    /// Radial flowering, bowing, and CRDL parameters.
    pub core_mechanics: Ebr2MechanicsJson,
}

/// Result summary for a single EBR-II `SHRT` transient run.
#[derive(Clone, Debug, PartialEq)]
pub struct ShrtTransientSummary {
    /// Scenario label.
    pub label: String,
    /// Total simulated physical duration `[s]`.
    pub duration_s: f64,
    /// Wall-clock execution time `[s]`.
    pub wall_s: f64,
    /// Speedup factor `duration_s / wall_s` relative to real time.
    pub realtime_speedup: f64,
    /// Peak primary core temperature reached during transient `[K]`.
    pub peak_core_t_k: f64,
    /// Final primary mass flow rate at `t = duration_s` `[kg/s]`.
    pub final_mdot_kg_s: f64,
    /// Final buoyancy natural-circulation head `[Pa]`.
    pub final_buoyancy_head_pa: f64,
    /// Final residual pump head `[Pa]`.
    pub final_pump_head_pa: f64,
    /// Maximum single-step relative energy balance error.
    pub max_step_energy_rel_err: f64,
    /// Final cumulative relative energy balance error.
    pub final_cum_energy_rel_err: f64,
    /// Passive core-mechanics feedback evaluated at peak transient temperatures.
    pub mechanics_feedback: CoreMechanicsFeedback,
}

/// Combined summary for both `SHRT-17` and `SHRT-45R`.
#[derive(Clone, Debug, PartialEq)]
pub struct Ebr2StudySummary {
    /// Benchmark name.
    pub name: String,
    /// Protected loss-of-flow transient (`SHRT-17`).
    pub shrt_17: ShrtTransientSummary,
    /// Unprotected loss-of-flow transient (`SHRT-45R`).
    pub shrt_45r: ShrtTransientSummary,
}

// - functions section                                                                - //

/// Returns the default path to `ebr2_shrt.json` relative to the crate root.
///
/// # Examples
///
/// ```
/// let p = ebr2_model::default_config_path();
/// assert_eq!(p.file_name().and_then(|s| s.to_str()), Some("ebr2_shrt.json"));
/// ```
#[must_use]
pub fn default_config_path() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join(DEFAULT_CONFIG_REL)
}

/// Loads and parses `ebr2_shrt.json` from `cfg_path`.
///
/// # Errors
/// Returns [`SfrError::InvalidSpec`] if reading or JSON deserialization fails.
pub fn load_ebr2_config(cfg_path: &Path) -> Result<Ebr2BenchmarkConfig> {
    let raw = fs::read_to_string(cfg_path).map_err(|err| {
        SfrError::InvalidSpec(format!(
            "failed to read EBR-II config {}: {err}",
            cfg_path.display()
        ))
    })?;
    serde_json::from_str(&raw).map_err(|err| {
        SfrError::InvalidSpec(format!(
            "failed to parse EBR-II config {}: {err}",
            cfg_path.display()
        ))
    })
}

/// Runs both `SHRT-17` and `SHRT-45R` `300 s` transients and evaluates core-mechanics feedback.
///
/// # Examples
///
/// ```
/// let s = ebr2_model::run_ebr2_study(&ebr2_model::default_config_path())?;
/// assert!(s.shrt_45r.peak_core_t_k > s.shrt_17.peak_core_t_k);
/// assert!(s.shrt_45r.final_cum_energy_rel_err < 1.0e-12);
/// # Ok::<(), Box<dyn std::error::Error>>(())
/// ```
///
/// # Errors
/// Returns [`SfrError`] if config loading, loop validation, transient integration, or
/// core-mechanics evaluation fails.
pub fn run_ebr2_study(cfg_path: &Path) -> Result<Ebr2StudySummary> {
    let cfg = load_ebr2_config(cfg_path)?;
    let loop_cfg = PlantLoopConfig {
        primary_mass_kg: cfg.plant_loop.primary_mass_kg,
        secondary_mass_kg: cfg.plant_loop.secondary_mass_kg,
        primary_dz_m: cfg.plant_loop.primary_dz_m,
        cp_primary_j_kgk: cfg.plant_loop.cp_primary_j_kgk,
        cp_secondary_j_kgk: cfg.plant_loop.cp_secondary_j_kgk,
        rho_ref_kg_m3: cfg.plant_loop.rho_ref_kg_m3,
        t_ref_k: cfg.plant_loop.t_ref_k,
        beta_k_inv: cfg.plant_loop.beta_k_inv,
        ua_ihx_w_k: cfg.plant_loop.ua_ihx_w_k,
        ua_sink_w_k: cfg.plant_loop.ua_sink_w_k,
        dp_pump_nom_pa: cfg.plant_loop.dp_pump_nom_pa,
        tau_pump_s: cfg.plant_loop.tau_pump_s,
        inertia_l_over_a_m_inv: cfg.plant_loop.inertia_l_over_a_m_inv,
        k_laminar_pa_s_kg: cfg.plant_loop.k_laminar_pa_s_kg,
        k_quad_pa_s2_kg2: cfg.plant_loop.k_quad_pa_s2_kg2,
        mdot_secondary_kg_s: cfg.plant_loop.mdot_secondary_kg_s,
    };
    let mech_cfg = CoreMechanicsConfig {
        t_ref_k: cfg.core_mechanics.t_ref_k,
        alpha_diagrid_k_inv: cfg.core_mechanics.alpha_diagrid_k_inv,
        alpha_duct_k_inv: cfg.core_mechanics.alpha_duct_k_inv,
        alpha_crdl_k_inv: cfg.core_mechanics.alpha_crdl_k_inv,
        alpha_vessel_k_inv: cfg.core_mechanics.alpha_vessel_k_inv,
        l_active_mid_m: cfg.core_mechanics.l_active_mid_m,
        l_aclp_m: cfg.core_mechanics.l_aclp_m,
        l_tlp_m: cfg.core_mechanics.l_tlp_m,
        l_crdl_m: cfg.core_mechanics.l_crdl_m,
        l_vessel_m: cfg.core_mechanics.l_vessel_m,
        radial_reactivity_coeff_pcm: cfg.core_mechanics.radial_reactivity_coeff_pcm,
        crdl_reactivity_coeff_pcm_per_cm: cfg
            .core_mechanics
            .crdl_reactivity_coeff_pcm_per_cm,
        ..CoreMechanicsConfig::sfr_reference()
    };

    let shrt_17 = run_single_shrt(&cfg, &loop_cfg, &mech_cfg, &cfg.scenarios.shrt_17)?;
    let shrt_45r = run_single_shrt(&cfg, &loop_cfg, &mech_cfg, &cfg.scenarios.shrt_45r)?;

    Ok(Ebr2StudySummary {
        name: cfg.name,
        shrt_17,
        shrt_45r,
    })
}

fn run_single_shrt(
    cfg: &Ebr2BenchmarkConfig,
    loop_cfg: &PlantLoopConfig,
    mech_cfg: &CoreMechanicsConfig,
    scenario: &Ebr2ScenarioJson,
) -> Result<ShrtTransientSummary> {
    let solver = PlantLoopSolver::try_new(loop_cfg.clone())?;
    let mut state = PlantLoopState::try_new(
        loop_cfg,
        cfg.plant_loop.initial_primary_t_k,
        cfg.plant_loop.initial_secondary_t_k,
        cfg.plant_loop.mdot_primary_nom_kg_s,
    )?;

    let n_steps_f = (cfg.duration_s / cfg.dt_s).round();
    if !n_steps_f.is_finite() || n_steps_f < 1.0 {
        return Err(SfrError::InvalidSpec(
            "invalid EBR-II duration_s / dt_s ratio".to_string(),
        ));
    }
    let mut n_steps = 0_usize;
    let mut t_acc = 0.0_f64;
    while t_acc + 0.5 * cfg.dt_s < cfg.duration_s {
        n_steps += 1;
        t_acc += cfg.dt_s;
    }

    let t0 = Instant::now();
    let mut peak_core_t_k = state.primary_t_k[0];
    let mut peak_inlet_t_k = state.primary_t_k[3];
    let mut max_step_energy_rel_err = 0.0_f64;
    let mut final_buoy = 0.0_f64;
    let mut final_pump = 0.0_f64;
    let mut final_cum_err = 0.0_f64;

    // Step the coupled 7-node backward-Euler plant loop (4 primary + 3 secondary control volumes),
    // where internal advection and IHX heat-transfer fluxes telescope to preserve energy < 1e-12.
    for step_idx in 0..n_steps {
        let t_now = state.time_s;
        let frac = scenario.decay_heat_asymp_frac
            + (1.0 - scenario.decay_heat_asymp_frac)
                * (-t_now / scenario.power_decay_tau_s).exp();
        let q_core_w = scenario.thermal_power_nom_w * frac;
        let pump_active = step_idx == 0 && scenario.scram_active;
        let out =
            solver.step(&state, q_core_w, cfg.t_sink_amb_k, pump_active, cfg.dt_s)?;
        state = out.state;
        peak_core_t_k = peak_core_t_k.max(state.primary_t_k[0]);
        peak_inlet_t_k = peak_inlet_t_k.max(state.primary_t_k[3]);
        max_step_energy_rel_err = max_step_energy_rel_err.max(out.step_energy_rel_error);
        final_buoy = out.dp_buoyancy_pa;
        final_pump = out.dp_pump_pa;
        final_cum_err = out.cumulative_energy_rel_error;
    }
    let wall_s = t0.elapsed().as_secs_f64().max(1.0e-9);
    let realtime_speedup = state.time_s / wall_s;

    let mech_state = CoreMechanicsState {
        t_inlet_k: peak_inlet_t_k.max(mech_cfg.t_ref_k + 15.0),
        t_outlet_k: peak_core_t_k.max(mech_cfg.t_ref_k + 100.0),
        assemblies: build_representative_ring(&cfg.core_mechanics),
    };
    let mechanics_feedback = evaluate_core_mechanics(mech_cfg, &mech_state)?;

    Ok(ShrtTransientSummary {
        label: scenario.label.clone(),
        duration_s: state.time_s,
        wall_s,
        realtime_speedup,
        peak_core_t_k,
        final_mdot_kg_s: state.mdot_primary_kg_s,
        final_buoyancy_head_pa: final_buoy,
        final_pump_head_pa: final_pump,
        max_step_energy_rel_err,
        final_cum_energy_rel_err: final_cum_err,
        mechanics_feedback,
    })
}

fn build_representative_ring(m: &Ebr2MechanicsJson) -> Vec<AssemblyBowInput> {
    let radius_m = 0.28_f64;
    let mut ring = Vec::with_capacity(6);
    for idx in 0..6_usize {
        let angle =
            std::f64::consts::FRAC_PI_3 * f64::from(u8::try_from(idx).unwrap_or(0));
        let c = angle.cos();
        let s = angle.sin();
        ring.push(AssemblyBowInput {
            assembly_id: idx,
            radial_pos_m: [radius_m * c, radius_m * s],
            delta_t_grad_k_per_m: [m.radial_grad_k_per_m * c, m.radial_grad_k_per_m * s],
            aclp_initial_gap_m: m.aclp_initial_gap_m,
            tlp_initial_gap_m: m.tlp_initial_gap_m,
            pad_trial_traction_pa: [
                m.pad_trial_traction_pa * c,
                m.pad_trial_traction_pa * s,
            ],
        });
    }
    ring
}

// - tests section                                                                    - //

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ebr2_shrt17_and_shrt45r_conserve_energy_and_establish_natcirc() -> Result<()> {
        let summary = run_ebr2_study(&default_config_path())?;
        for s in [&summary.shrt_17, &summary.shrt_45r] {
            assert!((s.duration_s - 300.0).abs() < 1.0e-9);
            assert!(s.wall_s < s.duration_s);
            assert!(s.max_step_energy_rel_err < 1.0e-12);
            assert!(s.final_cum_energy_rel_err < 1.0e-12);
            assert!(s.final_mdot_kg_s > 0.0);
            assert!(s.final_buoyancy_head_pa > s.final_pump_head_pa);
            assert!(s.mechanics_feedback.total_reactivity_pcm < 0.0);
        }
        assert!(summary.shrt_45r.peak_core_t_k > summary.shrt_17.peak_core_t_k);
        Ok(())
    }
}
