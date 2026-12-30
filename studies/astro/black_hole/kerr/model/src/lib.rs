// SPDX-License-Identifier: MIT

//! Rotating Kerr black hole study model in outgoing Kerr-Schild coordinates.
//!
//! Loads canonical parameters from `config/kerr_bh.json`, verifies Bardeen
//! (1973) equatorial D-shadow asymmetry, checks Hamiltonian and angular
//! momentum conservation along grazing geodesics, and verifies `0`-ULP CPU vs.
//! CUDA-emulated parity for `atome_astro::kerr`.

#![forbid(unsafe_code)]

use std::f64::consts::FRAC_PI_2;
use std::fs;
use std::path::{Path, PathBuf};

use atome_astro::kerr::{
    KerrDiskCorona, KerrMetric, KerrRenderConfig, find_kerr_shadow_edge,
    render_kerr_frame_cpu, render_kerr_frame_cuda_emulated, trace_kerr_shadow_ray,
};
use atome_astro::ppm::{ToneMapMode, encode_ppm_p6_with_mode, sha256_hex};
use atome_astro::render::compare_frames_ulp;
use atome_study_cli::{StudyError, StudyResult};
use serde::Deserialize;

// - constants section                                                                - //

/// Default relative location of the canonical Kerr black hole config.
pub const DEFAULT_CONFIG_REL: &str = "../config/kerr_bh.json";

// - types section                                                                    - //

/// Canonical parameter set loaded from `config/kerr_bh.json`.
#[derive(Debug, Clone, Deserialize)]
pub struct KerrStudyConfig {
    /// Study identifier recorded in reports and logs.
    pub study_id: String,
    /// Geometric black hole mass `M` (`G = c = 1`).
    pub mass: f64,
    /// Dimensionless Kerr spin `a* = a / M in [0, 1)`.
    pub spin: f64,
    /// Outer spherical escape boundary radius in units of `M`.
    pub r_outer: f64,
    /// Peak accretion-disk extinction coefficient.
    pub disk_sigma0: f64,
    /// Peak spherical corona extinction coefficient.
    pub corona_sigma0: f64,
    /// Single-scattering albedo in `[0, 1)`.
    pub albedo: f64,
    /// Henyey-Greenstein scattering asymmetry factor `g`.
    pub hg_asymmetry: f64,
    /// Peak disk blackbody temperature (Kelvin).
    pub t_peak_k: f64,
    /// Orbital camera radius in units of `M`.
    pub camera_radius: f64,
    /// Camera elevation above the equatorial plane (radians).
    pub camera_elevation: f64,
    /// Vertical field of view (radians).
    pub fov_y_rad: f64,
    /// Maximum Hamiltonian RK4 + Woodcock steps per ray.
    pub max_steps: u32,
    /// Parity verification frame width (pixels).
    pub parity_width: usize,
    /// Parity verification frame height (pixels).
    pub parity_height: usize,
    /// Parity verification samples per pixel.
    pub parity_spp: u32,
    /// Master counter-PRNG seed.
    pub seed: u64,
}

/// Equatorial Bardeen (1973) shadow geometry metrics for a given spin `a*`.
#[derive(Debug, Clone, Copy)]
pub struct KerrShadowRow {
    /// Dimensionless spin `a*`.
    pub spin: f64,
    /// Outer event-horizon radius `r_+ / M`.
    pub r_plus_m: f64,
    /// Prograde equatorial ISCO radius `r_isco / M`.
    pub r_isco_m: f64,
    /// Left (prograde) equatorial shadow boundary `alpha_left / M`.
    pub alpha_left_m: f64,
    /// Right (retrograde) equatorial shadow boundary `alpha_right / M`.
    pub alpha_right_m: f64,
    /// Maximum Hamiltonian drift `|H|` on a grazing escape ray.
    pub max_abs_h: f64,
    /// Maximum axial angular-momentum drift `|dL_y|` on the grazing ray.
    pub max_abs_dly: f64,
}

/// Verification summary returned by [`run_kerr_verification`].
#[derive(Debug, Clone)]
pub struct KerrStudySummary {
    /// Study identifier from configuration.
    pub study_id: String,
    /// Verified equatorial shadow metrics for `cfg.spin`.
    pub shadow: KerrShadowRow,
    /// Maximum IEEE-754 ULP distance between CPU and GPU-emulated frames.
    pub max_ulp_diff: u64,
    /// Number of scalar channels with differing bit patterns.
    pub mismatched_channels: usize,
    /// Canonical IEEE-754 bit pattern of the red-channel sum.
    pub red_bits: u64,
    /// SHA-256 hex digest of the Lupton `asinh` encoded PPM frame.
    pub ppm_sha256: String,
    /// Total rays absorbed by the event horizon.
    pub horizon_absorptions: u64,
}

// - functions section                                                                - //

/// Returns the default path to `kerr_bh.json` relative to the crate root.
///
/// # Examples
///
/// ```
/// let p = kerr_bh_model::default_config_path();
/// assert_eq!(p.file_name().and_then(|s| s.to_str()), Some("kerr_bh.json"));
/// assert!(p.exists());
/// ```
#[must_use]
pub fn default_config_path() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join(DEFAULT_CONFIG_REL)
}

/// Loads and parses a [`KerrStudyConfig`] JSON file from `path`.
///
/// # Errors
///
/// Returns an error if reading or deserializing the configuration file fails.
pub fn load_config(path: &Path) -> StudyResult<KerrStudyConfig> {
    let raw = fs::read_to_string(path)
        .map_err(|e| StudyError::io(format!("read '{}'", path.display()), e))?;
    serde_json::from_str(&raw)
        .map_err(|e| StudyError::Runtime(format!("parse '{}': {e}", path.display())))
}

/// Evaluates equatorial Bardeen shadow edges and invariant drift for `(mass, spin)`.
///
/// # Errors
///
/// Returns an error if `mass` or `spin` fall outside the valid Kerr domain.
pub fn evaluate_bardeen_shadow(mass: f64, spin: f64) -> StudyResult<KerrShadowRow> {
    let metric =
        KerrMetric::new(mass, spin).map_err(|e| StudyError::Runtime(e.to_string()))?;
    let alpha_left_m = find_kerr_shadow_edge(&metric, -1.0, 0.0) / mass;
    let alpha_right_m = find_kerr_shadow_edge(&metric, 1.0, 0.0) / mass;
    let (_, max_abs_h, max_abs_dly) =
        trace_kerr_shadow_ray(&metric, (alpha_right_m + 0.45) * mass, 0.0);
    Ok(KerrShadowRow {
        spin,
        r_plus_m: metric.horizon_radius() / mass,
        r_isco_m: metric.isco_prograde() / mass,
        alpha_left_m,
        alpha_right_m,
        max_abs_h,
        max_abs_dly,
    })
}

/// Runs Kerr Bardeen-shadow verification and `0`-ULP CPU/GPU-emulated parity.
///
/// # Errors
///
/// Returns an error on invalid config, shadow mismatch, excessive Hamiltonian
/// drift, or non-zero ULP parity difference.
pub fn run_kerr_verification(cfg: &KerrStudyConfig) -> StudyResult<KerrStudySummary> {
    let shadow = evaluate_bardeen_shadow(cfg.mass, cfg.spin)?;
    if shadow.max_abs_h >= 1.0e-3 || shadow.max_abs_dly >= 1.0e-3 {
        return Err(StudyError::GateFailed(format!(
            "Kerr invariant drift too large: |H|={:.3e} |dLy|={:.3e}",
            shadow.max_abs_h, shadow.max_abs_dly
        )));
    }

    let metric = KerrMetric::new(cfg.mass, cfg.spin)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let base_medium = KerrDiskCorona::from_metric(&metric);
    let medium = KerrDiskCorona {
        r_outer: cfg.r_outer,
        disk_sigma0: cfg.disk_sigma0,
        corona_sigma0: cfg.corona_sigma0,
        albedo: cfg.albedo,
        hg_asymmetry: cfg.hg_asymmetry,
        t_peak_k: cfg.t_peak_k,
        ..base_medium
    };
    let render_cfg = KerrRenderConfig {
        width: cfg.parity_width,
        height: cfg.parity_height,
        spp: cfg.parity_spp,
        max_steps: cfg.max_steps,
        seed: cfg.seed,
        frame_index: 0,
        camera_radius: cfg.camera_radius,
        camera_azimuth: FRAC_PI_2,
        camera_elevation: cfg.camera_elevation,
        fov_y_rad: cfg.fov_y_rad,
        ..KerrRenderConfig::default()
    };

    let cpu = render_kerr_frame_cpu(&render_cfg, &medium)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let gpu = render_kerr_frame_cuda_emulated(&render_cfg, &medium)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let report =
        compare_frames_ulp(&cpu, &gpu).map_err(|e| StudyError::Runtime(e.to_string()))?;
    if report.max_ulp_diff != 0 || report.mismatched_channels != 0 {
        return Err(StudyError::GateFailed(format!(
            "Kerr parity violation: max_ulp={} mismatched={}",
            report.max_ulp_diff, report.mismatched_channels
        )));
    }

    let ppm = encode_ppm_p6_with_mode(&cpu, 0.0, ToneMapMode::LuptonAsinh);
    Ok(KerrStudySummary {
        study_id: cfg.study_id.clone(),
        shadow,
        max_ulp_diff: report.max_ulp_diff,
        mismatched_channels: report.mismatched_channels,
        red_bits: cpu.red_channel_sum.to_bits(),
        ppm_sha256: sha256_hex(&ppm),
        horizon_absorptions: cpu.horizon_absorptions,
    })
}

// - tests section                                                                    - //

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn extremal_kerr_matches_bardeen_shadow_and_zero_ulp_parity() -> StudyResult<()> {
        let cfg = load_config(&default_config_path())?;
        let summary = run_kerr_verification(&cfg)?;
        assert!((-2.20..=-2.00).contains(&summary.shadow.alpha_left_m));
        assert!((6.90..=7.25).contains(&summary.shadow.alpha_right_m));
        assert_eq!(summary.max_ulp_diff, 0);
        assert_eq!(summary.mismatched_channels, 0);
        Ok(())
    }

    #[test]
    fn zero_spin_recovers_symmetric_schwarzschild_shadow() -> StudyResult<()> {
        let row = evaluate_bardeen_shadow(1.0, 0.0)?;
        assert!((row.r_plus_m - 2.0).abs() < 1.0e-9);
        assert!((row.r_isco_m - 6.0).abs() < 1.0e-9);
        assert!((row.alpha_left_m + row.alpha_right_m).abs() < 0.05);
        assert!((row.alpha_right_m - 5.20).abs() < 0.08);
        Ok(())
    }
}
