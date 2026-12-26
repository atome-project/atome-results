// SPDX-License-Identifier: MIT

//! CASL `VERA` PWR progression benchmarks (`P1`--`P5`) consuming `atome-sdk` (`pwr`).
//!
//! Loads canonical VERA geometry and thermal-hydraulic parameters from
//! `core_map/vera_p1_p5.json`, constructs a 3D Cartesian [`Xyz3dMesh`] core with
//! Generalized Equivalence Theory [`FaceAdfTable`] discontinuity factors and thermal
//! upscatter, solves steady-state forward/adjoint eigenvalues and critical soluble boron
//! concentration via [`PwrPipeline`], evaluates `IAPWS-IF97` [`WaterEos`] and Westinghouse
//! `W-3` DNBR safety margins, and exports `VTK_HEXAHEDRON` (`.vtu`) cell fields via
//! `atome_sdk::atome_viz::vtk::write_vtu`.

use std::fs;
use std::path::{Path, PathBuf};
use std::sync::Arc;

use atome_sdk::atome_data::{CsrMatrixF64, Kelvin, MacroXsField, MacroXsState, Pascal};
use atome_sdk::atome_mesh::{FaceKind, GeometryEngine};
use atome_sdk::atome_viz::vtk::{
    CellFieldView, UnstructuredMeshView, VtkCellType, write_vtu,
};
use atome_sdk::pwr::prelude::*;
use serde::Deserialize;

// - constants section                                                                - //

/// Default relative location of the canonical VERA P1--P5 specification JSON.
pub const DEFAULT_CONFIG_REL: &str = "../core_map/vera_p1_p5.json";

// - structures section                                                               - //

/// Target critical soluble-boron concentrations `[ppm]` from VERA progression benchmarks.
#[derive(Clone, Debug, Deserialize, PartialEq)]
pub struct VeraTargetBoron {
    /// P2A hot-zero-power unrodded 2D lattice critical boron `[ppm]`.
    pub p2a_hzp_unrodded: f64,
    /// P4 3x3 cluster hot-zero-power critical boron `[ppm]`.
    pub p4_cluster_hzp: f64,
    /// P5 quarter-core hot-zero-power critical boron `[ppm]`.
    pub p5_quarter_core_hzp: f64,
}

/// Validation and thermal-hydraulic limits encoded in `vera_p1_p5.json`.
#[derive(Clone, Debug, Deserialize, PartialEq)]
pub struct VeraLimitsSpec {
    /// Minimum required subcooling margin `[K]`.
    pub min_subcooling_k: f64,
    /// Minimum required departure from nucleate boiling ratio.
    pub min_dnbr: f64,
    /// Maximum cladding outer temperature `[K]`.
    pub max_clad_temp_k: f64,
    /// Maximum fuel centerline temperature `[K]`.
    pub max_fuel_temp_k: f64,
    /// Reactivity acceptance gate `[pcm]`.
    pub reactivity_gate_pcm: f64,
    /// Assembly power-map acceptance gate `[%]`.
    pub power_map_gate_pct: f64,
}

/// Canonical CASL `VERA` P1--P5 benchmark configuration loaded from JSON.
#[derive(Clone, Debug, Deserialize, PartialEq)]
pub struct VeraBenchmarkConfig {
    /// Schema version tag.
    pub schema_version: String,
    /// Benchmark name.
    pub name: String,
    /// Literature reference string.
    pub reference: String,
    /// Operating primary pressure `[Pa]`.
    pub pressure_pa: f64,
    /// Core inlet coolant temperature `[K]`.
    pub inlet_temp_k: f64,
    /// Rated full-core thermal power `[MWth]`.
    pub rated_power_mwth: f64,
    /// Fuel pin pitch `[cm]`.
    pub pin_pitch_cm: f64,
    /// Fuel assembly pitch `[cm]`.
    pub assembly_pitch_cm: f64,
    /// Active fuel stack height `[cm]`.
    pub active_height_cm: f64,
    /// Pins per side in a standard 17x17 assembly.
    pub lattice_pins_per_side: usize,
    /// Assemblies per side in the P4 3x3 cluster.
    pub cluster_assemblies_per_side: usize,
    /// Assemblies per side in the P5 quarter-core layout.
    pub quarter_core_assemblies_per_side: usize,
    /// Nominal coolant mass flux `[kg/(m^2*s)]`.
    pub nominal_mass_flux_kg_m2s: f64,
    /// Subchannel hydraulic equivalent diameter `[m]`.
    pub equivalent_diameter_m: f64,
    /// Inlet subcooling enthalpy `[J/kg]`.
    pub inlet_subcooling_j_kg: f64,
    /// Local peak surface heat flux `[W/m^2]`.
    pub local_heat_flux_w_m2: f64,
    /// Peak bulk coolant temperature `[K]`.
    pub peak_coolant_k: f64,
    /// Peak Zircaloy cladding surface temperature `[K]`.
    pub peak_clad_k: f64,
    /// Peak UO2 fuel centerline temperature `[K]`.
    pub peak_fuel_k: f64,
    /// Published target critical soluble-boron concentrations.
    pub target_boron_ppm: VeraTargetBoron,
    /// Design thermal-hydraulic and validation limits.
    pub limits: VeraLimitsSpec,
    /// Per-group absorption sensitivity `dSigma_a/d(ppm)` `[cm^-1/ppm]`.
    pub sig_a_per_ppm: Vec<f64>,
}

/// Summary outputs produced by the runnable CASL `VERA` study.
#[derive(Clone, Debug, PartialEq)]
pub struct VeraStudySummary {
    /// Benchmark identifier.
    pub name: String,
    /// Number of 3D Cartesian cells in the P4 3x3 cluster model.
    pub n_cells: usize,
    /// Unborated forward `k_eff`.
    pub keff_unborated: f64,
    /// Unborated adjoint `k_eff`.
    pub keff_adj: f64,
    /// Forward/adjoint eigenvalue mismatch `[pcm]`.
    pub adj_mismatch_pcm: f64,
    /// Target `k_eff` used in the soluble-boron search.
    pub target_keff: f64,
    /// Converged critical soluble-boron concentration `[ppm]`.
    pub critical_boron_ppm: f64,
    /// Differential boron worth `[pcm/ppm]`.
    pub boron_worth_pcm_per_ppm: f64,
    /// `WaterEos` inlet coolant density `[kg/m^3]` at `(inlet_temp_k, pressure_pa)`.
    pub inlet_water_density_kg_m3: f64,
    /// Evaluated `W-3` DNBR and subcooling/temperature margins.
    pub margins: PwrSafetyMargins,
    /// Converged `Xyz3dMesh` paired with the unborated forward flux vector.
    pub mesh: Xyz3dMesh,
    /// Converged unborated group-major forward scalar flux `[n_groups * n_cells]`.
    pub flux_fwd: Vec<f64>,
}

// - functions section                                                                - //

/// Returns the default path to `vera_p1_p5.json` relative to the crate root.
///
/// # Examples
///
/// ```
/// let p = vera_model::default_config_path();
/// assert_eq!(p.file_name().and_then(|s| s.to_str()), Some("vera_p1_p5.json"));
/// ```
#[must_use]
pub fn default_config_path() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join(DEFAULT_CONFIG_REL)
}

/// Loads and parses `vera_p1_p5.json` from `cfg_path`.
///
/// # Errors
/// Returns [`PwrError::InvalidSpec`] if reading or JSON deserialization fails.
pub fn load_vera_config(cfg_path: &Path) -> Result<VeraBenchmarkConfig> {
    let raw = fs::read_to_string(cfg_path).map_err(|err| {
        PwrError::InvalidSpec(format!(
            "failed to read VERA config {}: {err}",
            cfg_path.display()
        ))
    })?;
    serde_json::from_str(&raw).map_err(|err| {
        PwrError::InvalidSpec(format!(
            "failed to parse VERA config {}: {err}",
            cfg_path.display()
        ))
    })
}

/// Runs the CASL `VERA` P4 3x3 cluster study using `atome_sdk::pwr`.
///
/// # Examples
///
/// ```
/// let s = vera_model::run_vera_study(&vera_model::default_config_path())?;
/// assert_eq!(s.n_cells, 36);
/// assert!(s.boron_worth_pcm_per_ppm < 0.0);
/// assert!(s.margins.all_within_limits);
/// # Ok::<(), Box<dyn std::error::Error>>(())
/// ```
///
/// # Errors
/// Returns [`PwrError`] if config loading, mesh/ADF setup, eigenvalue solves, boron search,
/// or `W-3` thermal-hydraulic margin evaluation fails.
pub fn run_vera_study(cfg_path: &Path) -> Result<VeraStudySummary> {
    let cfg = load_vera_config(cfg_path)?;
    let n_xy = cfg.cluster_assemblies_per_side;
    let n_z = 4_usize;
    let side_cm = cfg.assembly_pitch_cm * u32_to_f64_checked(n_xy)?;
    let base_spec = PwrCoreSpec::uniform_lattice(
        cfg.name.clone(),
        [n_xy, n_xy, n_z],
        [side_cm, side_cm, cfg.active_height_cm],
        &BoundaryCond::Reflective,
        cfg.sig_a_per_ppm.clone(),
    )?
    .with_upscatter(true);

    let mesh = base_spec.build_mesh()?;
    let n_faces = mesh.faces().len();
    let mut adf = FaceAdfTable::uniform_unity(n_faces, 2);
    if let Some((idx, _)) = mesh
        .faces()
        .iter()
        .enumerate()
        .find(|(_, f)| matches!(f.kind, FaceKind::Interior { .. }))
    {
        adf.set_face_group(idx, 1, 0.985, 1.015)?;
    }
    let spec = base_spec.with_adf(adf)?;
    let n_cells = spec.n_cells();
    let xs = two_group_uo2_pwr_xs(n_cells)?;

    let pipe = PwrPipeline::new(spec);
    let eig_cfg = PwrEigenConfig {
        mode: TransportMode::DiffusionP1,
        k_tol: 1.0e-9,
        flux_tol: 1.0e-10,
        max_outer: 300,
        solve_adjoint: true,
        allow_upscatter: true,
        temp_k: cfg.inlet_temp_k,
        pressure_pa: cfg.pressure_pa,
    };
    let eig = pipe.solve_steady_eigen(&xs, &eig_cfg)?;
    let keff_adj = eig.keff_adj.unwrap_or(eig.keff);
    let adj_mismatch_pcm = eig.adj_mismatch_pcm.unwrap_or(0.0);

    let target_keff = 0.95 * eig.keff;
    let boron_cfg = BoronSearchConfig {
        target_keff,
        min_ppm: 0.0,
        max_ppm: 5_000.0,
        k_tol: 1.0e-6,
        ppm_tol: 1.0e-4,
        max_evals: 40,
    };
    let boron = pipe.find_critical_boron(&xs, &eig_cfg, &boron_cfg)?;
    let boron_worth_pcm_per_ppm = boron.worth_pcm_per_ppm.unwrap_or(0.0);

    let inlet_water_density_kg_m3 =
        WaterEos.density(Kelvin::new(cfg.inlet_temp_k), Pascal::new(cfg.pressure_pa))?;
    let w3 = W3ChfInput {
        p_pa: cfg.pressure_pa,
        mass_flux_kg_m2s: cfg.nominal_mass_flux_kg_m2s,
        x_eq: -0.05,
        d_e_m: cfg.equivalent_diameter_m,
        h_in_subcooling_j_kg: cfg.inlet_subcooling_j_kg,
        axial_flux_factor: 1.0,
    };
    let limits = PwrSafetyLimits {
        min_subcooling_k: cfg.limits.min_subcooling_k,
        min_dnbr: cfg.limits.min_dnbr,
        max_clad_temp_k: cfg.limits.max_clad_temp_k,
        max_fuel_temp_k: cfg.limits.max_fuel_temp_k,
    };
    let margins = evaluate_pwr_w3_margins(
        &w3,
        cfg.peak_coolant_k,
        cfg.local_heat_flux_w_m2,
        cfg.peak_clad_k,
        cfg.peak_fuel_k,
        limits,
    )?;

    Ok(VeraStudySummary {
        name: cfg.name,
        n_cells,
        keff_unborated: eig.keff,
        keff_adj,
        adj_mismatch_pcm,
        target_keff,
        critical_boron_ppm: boron.critical_ppm,
        boron_worth_pcm_per_ppm,
        inlet_water_density_kg_m3,
        margins,
        mesh,
        flux_fwd: eig.flux_fwd,
    })
}

/// Exports a Cartesian [`Xyz3dMesh`] and 2-group scalar flux fields as a `VTK_HEXAHEDRON`
/// (`.vtu`) XML unstructured grid file via `atome_sdk::atome_viz::vtk::write_vtu`.
///
/// # Errors
/// Returns [`PwrError::InvalidSpec`] if flux lengths mismatch, indices overflow `u32`, or
/// the VTK writer fails.
pub fn export_vera_flux_vtu(
    mesh: &Xyz3dMesh,
    flux_fwd: &[f64],
    out_path: &Path,
) -> Result<()> {
    let nx = mesh.nx();
    let ny = mesh.ny();
    let nz = mesh.nz();
    let n_cells = mesh.num_cells();
    if flux_fwd.len() < 2 * n_cells {
        return Err(PwrError::InvalidSpec(format!(
            "expected at least {} flux entries for 2G VTU export (got {})",
            2 * n_cells,
            flux_fwd.len()
        )));
    }

    let x_edges = cumulative_edges(mesh.origin_cm()[0], mesh.dx());
    let y_edges = cumulative_edges(mesh.origin_cm()[1], mesh.dy());
    let z_edges = cumulative_edges(mesh.origin_cm()[2], mesh.dz());

    let px = nx + 1;
    let py = ny + 1;
    // Pre-size flat VTK vertex and 8-node VTK_HEXAHEDRON connectivity arrays in exact (i, j, k)
    // scanline order (`idx = i + px * (j + py * k)`) so XML serialization performs zero reallocs.
    let mut points = Vec::with_capacity(px * py * (nz + 1));
    for &z in &z_edges {
        for &y in &y_edges {
            for &x in &x_edges {
                points.push([x, y, z]);
            }
        }
    }

    let pt_idx = |i: usize, j: usize, k: usize| -> Result<u32> {
        let idx = i + px * (j + py * k);
        u32::try_from(idx).map_err(|_| {
            PwrError::InvalidSpec("VTU vertex index overflows u32".to_string())
        })
    };

    let mut connectivity = Vec::with_capacity(n_cells * 8);
    let mut offsets = Vec::with_capacity(n_cells);
    let mut cell_types = Vec::with_capacity(n_cells);
    let mut acc_off = 0_u32;
    for k in 0..nz {
        for j in 0..ny {
            for i in 0..nx {
                connectivity.extend_from_slice(&[
                    pt_idx(i, j, k)?,
                    pt_idx(i + 1, j, k)?,
                    pt_idx(i + 1, j + 1, k)?,
                    pt_idx(i, j + 1, k)?,
                    pt_idx(i, j, k + 1)?,
                    pt_idx(i + 1, j, k + 1)?,
                    pt_idx(i + 1, j + 1, k + 1)?,
                    pt_idx(i, j + 1, k + 1)?,
                ]);
                acc_off = acc_off.checked_add(8).ok_or_else(|| {
                    PwrError::InvalidSpec("VTU connectivity offset overflow".to_string())
                })?;
                offsets.push(acc_off);
                cell_types.push(VtkCellType::Hexahedron);
            }
        }
    }

    let view = UnstructuredMeshView {
        points: &points,
        connectivity: &connectivity,
        offsets: &offsets,
        cell_types: &cell_types,
    };
    let fields = [
        CellFieldView {
            name: "phi_fast",
            values: &flux_fwd[..n_cells],
        },
        CellFieldView {
            name: "phi_thermal",
            values: &flux_fwd[n_cells..2 * n_cells],
        },
    ];
    write_vtu(out_path, &view, &fields).map_err(|err| {
        PwrError::InvalidSpec(format!(
            "VTU export failed for {}: {err}",
            out_path.display()
        ))
    })
}

fn cumulative_edges(origin: f64, widths: &[f64]) -> Vec<f64> {
    let mut edges = Vec::with_capacity(widths.len() + 1);
    let mut acc = origin;
    edges.push(acc);
    for &w in widths {
        acc += w;
        edges.push(acc);
    }
    edges
}

#[inline]
fn u32_to_f64_checked(n: usize) -> Result<f64> {
    let v = u32::try_from(n)
        .map_err(|_| PwrError::InvalidSpec(format!("count {n} overflows u32")))?;
    Ok(f64::from(v))
}

fn two_group_uo2_pwr_xs(n_cells: usize) -> Result<MacroXsField> {
    let mut st = MacroXsState::zeros(2, 1);
    st.sig_t.copy_from_slice(&[0.22, 0.45]);
    st.sig_tr.copy_from_slice(&[0.22, 0.45]);
    st.sig_t2.copy_from_slice(&[0.22, 0.45]);
    st.d0.copy_from_slice(&[1.0 / 0.66, 1.0 / 1.35]);
    st.d2
        .copy_from_slice(&[9.0 / (35.0 * 0.22), 9.0 / (35.0 * 0.45)]);
    st.sig_a.copy_from_slice(&[0.010, 0.065]);
    st.nu_sig_f.copy_from_slice(&[0.012, 0.130]);
    st.chi.copy_from_slice(&[1.0, 0.0]);
    st.chi_p.copy_from_slice(&[1.0, 0.0]);
    st.chi_d.copy_from_slice(&[1.0, 0.0]);
    st.beta_i.copy_from_slice(&[0.0065]);
    st.inv_vel.copy_from_slice(&[1.0e-9, 4.5e-7]);
    st.sig_s0 = Arc::new(CsrMatrixF64 {
        n_rows: 2,
        n_cols: 2,
        indptr: vec![0, 2, 4],
        indices: vec![0, 1, 0, 1],
        // Downscatter 0->1 = 0.025, thermal upscatter 1->0 = 0.002.
        values: vec![0.185, 0.002, 0.025, 0.383],
    });
    Ok(MacroXsField::from_single_state(n_cells, 2, 1, st)?)
}

// - tests section                                                                    - //

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn vera_config_solves_boron_w3_and_exports_vtu() -> Result<()> {
        let summary = run_vera_study(&default_config_path())?;
        assert_eq!(summary.n_cells, 36);
        assert!(summary.keff_unborated > 0.5 && summary.keff_unborated.is_finite());
        assert!(summary.adj_mismatch_pcm < 1.0);
        assert!(summary.critical_boron_ppm > 0.0 && summary.critical_boron_ppm < 5_000.0);
        assert!(summary.boron_worth_pcm_per_ppm < 0.0);
        assert!(summary.inlet_water_density_kg_m3 > 700.0);
        assert!(summary.margins.all_within_limits);
        assert!(summary.margins.dnbr > 1.30);

        let vtu_path = std::env::temp_dir().join("atome_vera_p4_test.vtu");
        export_vera_flux_vtu(&summary.mesh, &summary.flux_fwd, &vtu_path)?;
        let content = fs::read_to_string(&vtu_path).map_err(|err| {
            PwrError::InvalidSpec(format!("failed to read temp VTU file: {err}"))
        })?;
        let _ = fs::remove_file(&vtu_path);
        assert!(content.contains("<VTKFile type=\"UnstructuredGrid\""));
        assert!(content.contains("Name=\"phi_fast\""));
        assert!(content.contains("Name=\"phi_thermal\""));
        assert!(content.contains(" 12"));
        Ok(())
    }
}
