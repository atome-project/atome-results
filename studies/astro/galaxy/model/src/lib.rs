// SPDX-License-Identifier: MIT

//! Multi-population N-body galaxy dynamics study model consuming `atome-astro`.
//!
//! Loads canonical parameters from `config/galaxy_nbody.json`, verifies energy
//! and momentum conservation on the direct-sum parity cluster, evolves an
//! isolated spiral and major merger through the arena Barnes-Hut octree,
//! extracts an azimuthal rotation curve, and exercises the Z-up HDR splatting
//! renderer.

#![forbid(unsafe_code)]

use std::fs;
use std::path::{Path, PathBuf};

use atome_astro::galaxy::gravity::{compute_conservation, compute_rotation_curve};
use atome_astro::galaxy::ic::{
    GalaxyIcConfig, GalaxyPreset, generate_galaxy, generate_parity_cluster,
};
use atome_astro::galaxy::integrator::{initialize_accel, simulate_steps};
use atome_astro::galaxy::render::{GalaxyCamera, render_galaxy_hdr};
use atome_astro::galaxy::types::{RotationBin, SimParams, SolverKind};
use atome_study_cli::{StudyError, StudyResult};
use serde::Deserialize;

// - constants section                                                                - //

/// Default relative location of the canonical N-body galaxy study config.
pub const DEFAULT_CONFIG_REL: &str = "../config/galaxy_nbody.json";

// - types section                                                                    - //

/// Canonical parameter set loaded from `config/galaxy_nbody.json`.
#[derive(Debug, Clone, Deserialize)]
pub struct GalaxyStudyConfig {
    /// Study identifier recorded in reports and logs.
    pub study_id: String,
    /// Particle count for visual reference renders.
    pub n_particles_visual: usize,
    /// Integration step count for visual reference renders.
    pub steps_visual: u32,
    /// Particle count for fast workspace verification runs.
    pub n_particles_verify: usize,
    /// Integration step count for fast workspace verification runs.
    pub steps_verify: u32,
    /// Particle count for the `0`-ULP direct-sum parity cluster.
    pub parity_particles: usize,
    /// Leapfrog steps for the parity cluster.
    pub parity_steps: u32,
    /// Fixed leapfrog time step `dt`.
    pub dt: f64,
    /// Plummer gravitational softening length.
    pub softening: f64,
    /// Barnes-Hut multipole opening angle `theta`.
    pub theta: f64,
    /// Outer radius for rotation-curve binning.
    pub r_max_curve: f64,
    /// Number of radial bins in the rotation curve.
    pub n_bins_curve: usize,
    /// Master deterministic PRNG seed.
    pub seed: u64,
}

/// Conservation metrics captured for one evolved N-body scenario.
#[derive(Debug, Clone, Copy)]
pub struct ScenarioMetrics {
    /// Number of particles.
    pub n_particles: usize,
    /// Number of KDK leapfrog steps executed.
    pub steps: u32,
    /// Initial total energy `E_0`.
    pub e0: f64,
    /// Final total energy `E_f`.
    pub ef: f64,
    /// Relative energy drift `(E_f - E_0) / |E_0|`.
    pub rel_energy_drift: f64,
    /// Final virial ratio `2K / |W|`.
    pub virial_ratio: f64,
    /// Linear momentum drift `|P_f - P_0|`.
    pub momentum_drift: f64,
    /// IEEE-754 bit pattern of `E_f`.
    pub energy_bits: u64,
    /// IEEE-754 bit pattern of final particle-0 `x` coordinate.
    pub pos0_bits: u64,
}

/// Verification summary returned by [`run_galaxy_verification`].
#[derive(Debug, Clone)]
pub struct GalaxyStudySummary {
    /// Study identifier from configuration.
    pub study_id: String,
    /// Direct-sum parity cluster metrics.
    pub parity: ScenarioMetrics,
    /// Isolated spiral Barnes-Hut metrics.
    pub spiral: ScenarioMetrics,
    /// Major merger Barnes-Hut metrics.
    pub merger: ScenarioMetrics,
    /// Peak mean circular velocity in the spiral rotation curve.
    pub peak_v_circ: f64,
    /// Rendered verification thumbnail pixel count.
    pub preview_pixels: usize,
}

// - functions section                                                                - //

/// Returns the default path to `galaxy_nbody.json` relative to the crate root.
///
/// # Examples
///
/// ```
/// let p = galaxy_nbody_model::default_config_path();
/// assert_eq!(p.file_name().and_then(|s| s.to_str()), Some("galaxy_nbody.json"));
/// assert!(p.exists());
/// ```
#[must_use]
pub fn default_config_path() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join(DEFAULT_CONFIG_REL)
}

/// Loads and parses a [`GalaxyStudyConfig`] JSON file from `path`.
///
/// # Errors
///
/// Returns an error if reading or deserializing the configuration file fails.
pub fn load_config(path: &Path) -> StudyResult<GalaxyStudyConfig> {
    let raw = fs::read_to_string(path)
        .map_err(|e| StudyError::io(format!("read '{}'", path.display()), e))?;
    serde_json::from_str(&raw)
        .map_err(|e| StudyError::Runtime(format!("parse '{}': {e}", path.display())))
}

fn run_scenario(
    state: &mut atome_astro::galaxy::types::GalaxyState,
    params: &SimParams,
    solver: SolverKind,
    steps: u32,
) -> StudyResult<ScenarioMetrics> {
    initialize_accel(state, params, solver)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let c0 =
        compute_conservation(state).map_err(|e| StudyError::Runtime(e.to_string()))?;
    let cf = simulate_steps(state, params, solver, steps)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let rel = (cf.total_energy - c0.total_energy) / c0.total_energy.abs().max(1.0e-30);
    let dpx = cf.momentum[0] - c0.momentum[0];
    let dpy = cf.momentum[1] - c0.momentum[1];
    let dpz = cf.momentum[2] - c0.momentum[2];
    let p_drift = (dpx * dpx + dpy * dpy + dpz * dpz).sqrt();
    let pos0_bits = state.x.first().copied().unwrap_or(0.0).to_bits();
    Ok(ScenarioMetrics {
        n_particles: state.len(),
        steps,
        e0: c0.total_energy,
        ef: cf.total_energy,
        rel_energy_drift: rel,
        virial_ratio: cf.virial_ratio,
        momentum_drift: p_drift,
        energy_bits: cf.total_energy.to_bits(),
        pos0_bits,
    })
}

/// Computes `(metrics, rotation_curve)` for an evolved isolated spiral galaxy.
///
/// # Errors
///
/// Returns an error if IC generation, evolution, or conservation checks fail.
pub fn run_spiral_with_curve(
    cfg: &GalaxyStudyConfig,
    n_particles: usize,
    steps: u32,
) -> StudyResult<(ScenarioMetrics, Vec<RotationBin>)> {
    let params = SimParams {
        g_const: 1.0,
        softening: cfg.softening,
        dt: cfg.dt,
        theta: cfg.theta,
    };
    let mut state = generate_galaxy(&GalaxyIcConfig {
        preset: GalaxyPreset::IsolatedSpiral,
        n_particles,
        seed: cfg.seed,
    })
    .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let metrics = run_scenario(&mut state, &params, SolverKind::Tree, steps)?;
    let curve = compute_rotation_curve(&state, cfg.r_max_curve, cfg.n_bins_curve);
    Ok((metrics, curve))
}

/// Evolves the direct-sum parity cluster, spiral, and major merger scenarios.
///
/// # Errors
///
/// Returns an error if evolution fails, invariants drift beyond bounds, or HDR
/// rendering fails.
pub fn run_galaxy_verification(
    cfg: &GalaxyStudyConfig,
) -> StudyResult<GalaxyStudySummary> {
    let params = SimParams {
        g_const: 1.0,
        softening: cfg.softening,
        dt: cfg.dt,
        theta: cfg.theta,
    };

    let mut parity_state = generate_parity_cluster(cfg.parity_particles, cfg.seed)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let parity = run_scenario(
        &mut parity_state,
        &params,
        SolverKind::Direct,
        cfg.parity_steps,
    )?;
    if parity.rel_energy_drift.abs() > 1.0e-3 || parity.momentum_drift > 1.0e-11 {
        return Err(StudyError::GateFailed(format!(
            "parity cluster conservation failed: dE/E={:.3e} |dP|={:.3e}",
            parity.rel_energy_drift, parity.momentum_drift
        )));
    }

    let mut spiral_state = generate_galaxy(&GalaxyIcConfig {
        preset: GalaxyPreset::IsolatedSpiral,
        n_particles: cfg.n_particles_verify,
        seed: cfg.seed,
    })
    .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let spiral = run_scenario(
        &mut spiral_state,
        &params,
        SolverKind::Tree,
        cfg.steps_verify,
    )?;
    let curve = compute_rotation_curve(&spiral_state, cfg.r_max_curve, cfg.n_bins_curve);
    let peak_v_circ = curve.iter().map(|b| b.v_circ_mean).fold(0.0_f64, f64::max);

    let mut merger_state = generate_galaxy(&GalaxyIcConfig {
        preset: GalaxyPreset::MajorMerger,
        n_particles: cfg.n_particles_verify,
        seed: cfg.seed,
    })
    .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let merger = run_scenario(
        &mut merger_state,
        &params,
        SolverKind::Tree,
        cfg.steps_verify,
    )?;

    let cam = GalaxyCamera {
        width: 64,
        height: 48,
        show_background: false,
        ..GalaxyCamera::default()
    };
    let preview = render_galaxy_hdr(&spiral_state, &cam)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;

    Ok(GalaxyStudySummary {
        study_id: cfg.study_id.clone(),
        parity,
        spiral,
        merger,
        peak_v_circ,
        preview_pixels: preview.rgb_f32.len(),
    })
}

/// Evaluates the full visual-scale parity, spiral, and merger metrics.
///
/// # Errors
///
/// Returns an error if any scenario fails to evolve cleanly.
pub fn run_visual_summary(
    cfg: &GalaxyStudyConfig,
) -> StudyResult<(
    ScenarioMetrics,
    ScenarioMetrics,
    ScenarioMetrics,
    Vec<RotationBin>,
)> {
    let params = SimParams {
        g_const: 1.0,
        softening: cfg.softening,
        dt: cfg.dt,
        theta: cfg.theta,
    };
    let mut parity_state = generate_parity_cluster(cfg.parity_particles, cfg.seed)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let parity = run_scenario(
        &mut parity_state,
        &params,
        SolverKind::Direct,
        cfg.parity_steps,
    )?;
    let (spiral, curve) =
        run_spiral_with_curve(cfg, cfg.n_particles_visual, cfg.steps_visual)?;
    let mut merger_state = generate_galaxy(&GalaxyIcConfig {
        preset: GalaxyPreset::MajorMerger,
        n_particles: cfg.n_particles_visual,
        seed: cfg.seed,
    })
    .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let merger = run_scenario(
        &mut merger_state,
        &params,
        SolverKind::Tree,
        cfg.steps_visual,
    )?;
    Ok((parity, spiral, merger, curve))
}

// - tests section                                                                    - //

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn default_galaxy_study_conserves_energy_and_renders_preview() -> StudyResult<()> {
        let cfg = load_config(&default_config_path())?;
        let s = run_galaxy_verification(&cfg)?;
        assert!(s.parity.rel_energy_drift.abs() < 1.0e-3);
        assert!(s.spiral.virial_ratio.is_finite() && s.spiral.virial_ratio > 0.0);
        assert!(s.merger.virial_ratio.is_finite() && s.merger.virial_ratio > 0.0);
        assert!(s.peak_v_circ > 0.0);
        assert_eq!(s.preview_pixels, 64 * 48);
        Ok(())
    }
}
