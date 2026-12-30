// SPDX-License-Identifier: MIT

//! Schwarzschild black hole (`r_s = 2M`) study model consuming `atome-astro`.
//!
//! Loads canonical parameters from `config/schwarzschild_bh.json`, builds a
//! [`SchwarzschildDiskCorona`] participating medium, verifies `0`-ULP CPU vs.
//! CUDA-emulated wave-front parity, and checks unclamped Planck blackbody
//! normalization at `6000 K` together with Lupton `asinh` tone mapping.

#![forbid(unsafe_code)]

use std::fs;
use std::path::{Path, PathBuf};

use atome_astro::medium::{SchwarzschildDiskCorona, planck_blackbody_rgb};
use atome_astro::ppm::{ToneMapMode, encode_ppm_p6_with_mode, sha256_hex};
use atome_astro::render::{
    RenderConfig, compare_frames_ulp, render_frame_cpu, render_frame_cuda_emulated,
};
use atome_study_cli::{StudyError, StudyResult};
use serde::Deserialize;

// - constants section                                                                - //

/// Default relative location of the canonical Schwarzschild black hole config.
pub const DEFAULT_CONFIG_REL: &str = "../config/schwarzschild_bh.json";

// - types section                                                                    - //

/// Canonical parameter set loaded from `config/schwarzschild_bh.json`.
#[derive(Debug, Clone, Deserialize)]
pub struct SchwarzschildStudyConfig {
    /// Study identifier recorded in reports and logs.
    pub study_id: String,
    /// Schwarzschild event-horizon radius `r_s = 2M`.
    pub r_s: f64,
    /// Outer spherical escape boundary radius.
    pub r_outer: f64,
    /// Inner accretion-disk truncation radius.
    pub r_in: f64,
    /// Outer accretion-disk cutoff radius.
    pub r_out: f64,
    /// Peak accretion-disk extinction coefficient.
    pub disk_sigma0: f64,
    /// Peak spherical corona extinction coefficient.
    pub corona_sigma0: f64,
    /// Single-scattering albedo in `[0, 1)`.
    pub albedo: f64,
    /// Henyey-Greenstein scattering asymmetry factor `g`.
    pub hg_asymmetry: f64,
    /// Orbital camera radius in units of `M`.
    pub camera_radius: f64,
    /// Orbital camera azimuth angle (radians).
    pub camera_azimuth: f64,
    /// Camera elevation above the equatorial plane (radians).
    pub camera_elevation: f64,
    /// Vertical field of view (radians).
    pub fov_y_rad: f64,
    /// Maximum geodesic/Woodcock steps per ray.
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

/// Verification summary returned by [`run_schwarzschild_verification`].
#[derive(Debug, Clone)]
pub struct SchwarzschildStudySummary {
    /// Study identifier from configuration.
    pub study_id: String,
    /// Maximum IEEE-754 ULP distance between CPU and GPU-emulated frames.
    pub max_ulp_diff: u64,
    /// Number of scalar channels with differing bit patterns.
    pub mismatched_channels: usize,
    /// Canonical IEEE-754 bit pattern of the red-channel sum.
    pub red_bits: u64,
    /// SHA-256 hex digest of the Lupton `asinh` encoded PPM frame.
    pub ppm_sha256: String,
    /// Total accepted (real) Woodcock collisions.
    pub real_collisions: u64,
    /// Total rejected (virtual) Woodcock null-collisions.
    pub virtual_collisions: u64,
    /// Total geodesic-step and CSG boundary events.
    pub boundary_events: u64,
    /// Total rays absorbed by the event horizon.
    pub horizon_absorptions: u64,
}

// - functions section                                                                - //

/// Returns the default path to `schwarzschild_bh.json` relative to the crate root.
///
/// # Examples
///
/// ```
/// let p = schwarzschild_bh_model::default_config_path();
/// assert_eq!(p.file_name().and_then(|s| s.to_str()), Some("schwarzschild_bh.json"));
/// assert!(p.exists());
/// ```
#[must_use]
pub fn default_config_path() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join(DEFAULT_CONFIG_REL)
}

/// Loads and parses a [`SchwarzschildStudyConfig`] JSON file from `path`.
///
/// # Errors
///
/// Returns an error if reading or deserializing the configuration file fails.
pub fn load_config(path: &Path) -> StudyResult<SchwarzschildStudyConfig> {
    let raw = fs::read_to_string(path)
        .map_err(|e| StudyError::io(format!("read '{}'", path.display()), e))?;
    serde_json::from_str(&raw)
        .map_err(|e| StudyError::Runtime(format!("parse '{}': {e}", path.display())))
}

/// Runs the Schwarzschild Woodcock parity and Planck-normalization verification.
///
/// # Errors
///
/// Returns an error if ray tracing fails, CPU/GPU-emulated parity exceeds `0`
/// ULP, or the `6000 K` Planck reference deviates from neutral `[1, 1, 1]`.
pub fn run_schwarzschild_verification(
    cfg: &SchwarzschildStudyConfig,
) -> StudyResult<SchwarzschildStudySummary> {
    let ref_rgb = planck_blackbody_rgb(6_000.0);
    for (idx, &ch) in ref_rgb.iter().enumerate() {
        if (ch - 1.0).abs() > 1.0e-6 {
            return Err(StudyError::GateFailed(format!(
                "6000 K Planck channel {idx} drifted: {ch}"
            )));
        }
    }

    let medium = SchwarzschildDiskCorona {
        r_s: cfg.r_s,
        r_outer: cfg.r_outer,
        r_in: cfg.r_in,
        r_out: cfg.r_out,
        disk_sigma0: cfg.disk_sigma0,
        corona_sigma0: cfg.corona_sigma0,
        albedo: cfg.albedo,
        hg_asymmetry: cfg.hg_asymmetry,
    };
    let render_cfg = RenderConfig {
        width: cfg.parity_width,
        height: cfg.parity_height,
        spp: cfg.parity_spp,
        max_steps: cfg.max_steps,
        seed: cfg.seed,
        frame_index: 0,
        camera_radius: cfg.camera_radius,
        camera_azimuth: cfg.camera_azimuth,
        camera_elevation: cfg.camera_elevation,
        fov_y_rad: cfg.fov_y_rad,
    };

    let cpu = render_frame_cpu(&render_cfg, &medium)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let gpu = render_frame_cuda_emulated(&render_cfg, &medium)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let report =
        compare_frames_ulp(&cpu, &gpu).map_err(|e| StudyError::Runtime(e.to_string()))?;
    if report.max_ulp_diff != 0 || report.mismatched_channels != 0 {
        return Err(StudyError::GateFailed(format!(
            "parity violation: max_ulp={} mismatched={}",
            report.max_ulp_diff, report.mismatched_channels
        )));
    }

    let ppm = encode_ppm_p6_with_mode(&cpu, 0.0, ToneMapMode::LuptonAsinh);
    Ok(SchwarzschildStudySummary {
        study_id: cfg.study_id.clone(),
        max_ulp_diff: report.max_ulp_diff,
        mismatched_channels: report.mismatched_channels,
        red_bits: cpu.red_channel_sum.to_bits(),
        ppm_sha256: sha256_hex(&ppm),
        real_collisions: cpu.real_collisions,
        virtual_collisions: cpu.virtual_collisions,
        boundary_events: cpu.boundary_events,
        horizon_absorptions: cpu.horizon_absorptions,
    })
}

// - tests section                                                                    - //

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn default_schwarzschild_config_passes_zero_ulp_parity() -> StudyResult<()> {
        let cfg = load_config(&default_config_path())?;
        let summary = run_schwarzschild_verification(&cfg)?;
        assert_eq!(summary.max_ulp_diff, 0);
        assert_eq!(summary.mismatched_channels, 0);
        assert!(summary.horizon_absorptions > 0);
        assert!(summary.real_collisions > 0);
        Ok(())
    }
}
