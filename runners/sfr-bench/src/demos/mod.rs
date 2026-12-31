// SPDX-License-Identifier: MIT

//! Self-contained synthetic physics demo runners (`viz`, `eigen`, `deplete`, `th`, `transient`).

use std::path::PathBuf;

use atome_data::{
    CsrMatrixF64, DecayBranching, FissionYields, MacroXsField, NuclideData,
    TransmutationBranching, VtkGeometryData, encode_strictly_ascending_f64_keys,
};
use atome_kernel::cast::usize_to_f64;
use atome_viz::vtk::{CellFieldView, PvdSeriesWriter, UnstructuredMeshView, VtkCellType};

use crate::error::{CliError, CliResult};

pub(crate) mod depletion;
pub(crate) mod th;
pub(crate) mod transient;
pub(crate) mod transport;

pub use depletion::run_deplete_demo;
pub(crate) use depletion::{
    demo_deplete_bundle, deplete_demo_dims, pack_zone_macro_xs,
    run_deplete_demo_with_config,
};
pub use th::run_th_demo;
pub(crate) use th::{
    ThDemoMesh, ThScaleSpec, build_th_cell_state, build_th_demo_channels,
    build_th_demo_channels_with_spec, build_th_demo_mesh, build_th_demo_mesh_with_spec,
    demo_th_bundle, extract_th_q_cells, pack_th_cell_macro_xs, run_th_demo_with_config,
};
pub use transient::{run_kgh_bench, run_transient_demo};
pub(crate) use transport::{
    demo_two_group_hexz_xs, eigen_demo_dims, run_solve_eigen_demo_with_config,
    run_viz_demo_with_config, viz_demo_dims,
};
pub use transport::{run_solve_eigen_demo, run_viz_demo};

// - enumerations section                                                             - //
/// Resolution preset for internal demo and profiling drivers (`Fast` smoke vs. `Fine` reference).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum DemoScale {
    Fast,
    Fine,
}

// - shared two group nuclide helpers section                                         - //

/// Canonical 9-reaction names for synthetic multi-group bundles (`total` through `dest`).
pub(crate) const DEMO_RX_NAMES: [&str; 9] = [
    "total",
    "absorption",
    "capture",
    "fission",
    "n2n",
    "np",
    "nalpha",
    "nu_fission",
    "dest",
];

/// Canonical 5-reaction self-shielding names for synthetic multi-group bundles.
pub(crate) const DEMO_RX_SS_NAMES: [&str; 5] =
    ["total", "capture", "fission", "elastic", "p1_transport"];

/// Returns owned `(rx_names, rx_ss_names)` vectors matching [`DEMO_RX_NAMES`] and [`DEMO_RX_SS_NAMES`].
pub(crate) fn demo_2g_rx_names() -> (Vec<String>, Vec<String>) {
    (
        DEMO_RX_NAMES.into_iter().map(str::to_owned).collect(),
        DEMO_RX_SS_NAMES.into_iter().map(str::to_owned).collect(),
    )
}

/// Encoded `(temps, sqrt_t, sqrt_t_keys, s0_grid, ln_s0, ln_s0_keys)` axes for synthetic bundles.
pub(crate) type DemoTempS0Axes =
    (Vec<f64>, Vec<f64>, Vec<u64>, Vec<f64>, Vec<f64>, Vec<u64>);

/// Computes strictly ascending `sqrt(T)` and `ln(sigma0)` axes and monotonic keys for a bundle manifest.
///
/// # Errors
/// Returns [`CliError::Runtime`] if either axis fails strict-ascending key encoding.
pub(crate) fn demo_temp_s0_axes(
    temps: [f64; 2],
    s0_grid: [f64; 2],
    label: &str,
) -> CliResult<DemoTempS0Axes> {
    let temps_v = temps.to_vec();
    let sqrt_t: Vec<f64> = temps_v.iter().map(|t| t.sqrt()).collect();
    let sqrt_t_keys = encode_strictly_ascending_f64_keys(&sqrt_t, "sqrt_t")
        .map_err(|e| CliError::Runtime(format!("{label} sqrt_t: {e:?}")))?;
    let s0_v = s0_grid.to_vec();
    let ln_s0: Vec<f64> = s0_v.iter().map(|s| s.ln()).collect();
    let ln_s0_keys = encode_strictly_ascending_f64_keys(&ln_s0, "ln_s0")
        .map_err(|e| CliError::Runtime(format!("{label} ln_s0: {e:?}")))?;
    Ok((temps_v, sqrt_t, sqrt_t_keys, s0_v, ln_s0, ln_s0_keys))
}

/// Parameters for assembling a synthetic 2-group [`NuclideData`] entry across demos and benchmarks.
pub(crate) struct Demo2gNuclideSpec {
    pub(crate) zai: u32,
    pub(crate) atomic_mass_amu: f64,
    pub(crate) sig_c: [f64; 2],
    pub(crate) sig_f: [f64; 2],
    pub(crate) nu: [f64; 2],
    pub(crate) s0_col0: [f64; 2],
    pub(crate) s0_col1: [f64; 2],
    /// `(g0, g1)` multipliers converting diagonal `P0` scatter to diagonal `P1` scatter.
    pub(crate) s1_diag_fracs: [f64; 2],
    /// `(kappa_prompt_j, kappa_decay_j, kappa_capture_j)`.
    pub(crate) kappas_j: [f64; 3],
    pub(crate) f_factors: Vec<f64>,
    pub(crate) chi_prompt: [f64; 2],
    pub(crate) chi_delayed: Vec<f64>,
    pub(crate) nu_prompt: [f64; 2],
    pub(crate) nu_delayed: Vec<f64>,
    pub(crate) transmutation_branching: TransmutationBranching,
}

/// Builds a synthetic 2-group [`NuclideData`] entry with consistent `total`, `absorption`,
/// `nu_fission`, `dest`, and `P0`/`P1` CSR scattering matrices.
pub(crate) fn make_demo_2g_nuclide(spec: Demo2gNuclideSpec) -> NuclideData {
    let g = 2_usize;
    let n_rx = DEMO_RX_NAMES.len();
    let sig_a = [spec.sig_c[0] + spec.sig_f[0], spec.sig_c[1] + spec.sig_f[1]];
    let s0_diag = [spec.s0_col0[0], spec.s0_col1[1]];
    let sig_t = [
        sig_a[0] + spec.s0_col0[0] + spec.s0_col0[1],
        sig_a[1] + s0_diag[1],
    ];
    let mut sigma_inf = vec![0.0_f64; n_rx * g];
    for grp in 0..g {
        sigma_inf[grp] = sig_t[grp];
        sigma_inf[g + grp] = sig_a[grp];
        sigma_inf[2 * g + grp] = spec.sig_c[grp];
        sigma_inf[3 * g + grp] = spec.sig_f[grp];
        sigma_inf[7 * g + grp] = spec.nu[grp] * spec.sig_f[grp];
        sigma_inf[8 * g + grp] = sig_a[grp];
    }
    let s0 = CsrMatrixF64 {
        n_rows: 2,
        n_cols: 2,
        indptr: vec![0, 1, 3],
        indices: vec![0, 0, 1],
        values: vec![s0_diag[0], spec.s0_col0[1], spec.s0_col1[1]],
    };
    let s1 = CsrMatrixF64 {
        n_rows: 2,
        n_cols: 2,
        indptr: vec![0, 1, 2],
        indices: vec![0, 1],
        values: vec![
            spec.s1_diag_fracs[0] * s0_diag[0],
            spec.s1_diag_fracs[1] * s0_diag[1],
        ],
    };
    NuclideData {
        zai: spec.zai,
        atomic_mass_amu: spec.atomic_mass_amu,
        decay_lambda_s_inv: 0.0,
        lambda_sf_s_inv: 0.0,
        kappa_prompt_j: spec.kappas_j[0],
        kappa_decay_j: spec.kappas_j[1],
        kappa_capture_j: spec.kappas_j[2],
        sigma_inf,
        f_factors: spec.f_factors.into(),
        scatter_l: vec![s0, s1],
        chi_prompt: spec.chi_prompt.to_vec(),
        chi_delayed: spec.chi_delayed,
        nu_prompt: spec.nu_prompt.to_vec(),
        nu_delayed: spec.nu_delayed,
        decay_branching: DecayBranching {
            mode_id: Vec::new(),
            target_zais: Vec::new(),
            branching_ratios: Vec::new(),
        },
        transmutation_branching: spec.transmutation_branching,
        fission_yields: FissionYields {
            incident_energies_ev: Vec::new(),
            product_zais: Vec::new(),
            indep_yields: Vec::new(),
            cum_yields: Vec::new(),
            sf_product_zais: Vec::new(),
            sf_yields: Vec::new(),
        },
    }
}

/// Builds a 2-group self-shielding `f_factors` table (`n_rx_ss × 2 × 2 × 2`), writing `capt_grid`
/// into group `1` for either only capture (`rx == 1`) or all reactions (`capture_only == false`).
pub(crate) fn make_demo_2g_f_factors(
    n_rx_ss: usize,
    capt_grid: [f64; 4],
    capture_only: bool,
) -> Vec<f64> {
    let g = 2_usize;
    let mut out = Vec::with_capacity(n_rx_ss * 2 * 2 * g);
    for rx in 0..n_rx_ss {
        for t in 0..2 {
            for s in 0..2 {
                for grp in 0..g {
                    let apply = grp == 1 && (!capture_only || rx == 1);
                    out.push(if apply { capt_grid[t * 2 + s] } else { 1.0 });
                }
            }
        }
    }
    out
}

/// Builds an empty [`TransmutationBranching`] table.
#[inline]
pub(crate) fn empty_transmutation_branching() -> TransmutationBranching {
    TransmutationBranching {
        rx_id: Vec::new(),
        target_zais: Vec::new(),
        isomeric_ratios: Vec::new(),
    }
}

// - functions section                                                                - //
/// Generates `n + 1` uniformly spaced grid edges spanning `[0.0, max_cm]` `[cm]`.
#[inline]
pub(crate) fn uniform_edges(max_cm: f64, n: usize) -> Vec<f64> {
    (0..=n)
        .map(|i| usize_to_f64(i) * max_cm / usize_to_f64(n))
        .collect()
}

/// Converts `VtkGeometryData` cell codes and pushes one timestep into `writer`.
pub(crate) fn write_vtk_mesh(
    writer: &mut PvdSeriesWriter,
    timestep: f64,
    geom: &VtkGeometryData,
    fields: &[CellFieldView<'_>],
) -> CliResult<PathBuf> {
    let cell_types: Vec<VtkCellType> = geom
        .cell_types
        .iter()
        .map(|&code| VtkCellType::from_vtk_code(code).map_err(CliError::from))
        .collect::<CliResult<Vec<_>>>()?;
    let view = UnstructuredMeshView {
        points: &geom.points,
        connectivity: &geom.connectivity,
        offsets: &geom.offsets,
        cell_types: &cell_types,
    };
    writer
        .push_step(timestep, &view, fields)
        .map_err(|e| CliError::Runtime(format!("VTK write error: {e}")))
}

/// Builds a synthetic 1-group `MacroXsField` for fixed-source `SP3` visualization demos.
pub(crate) fn demo_xs_from_regions(regions: &[usize]) -> MacroXsField {
    let n_cells = regions.len();
    let mut sig_t = Vec::with_capacity(n_cells);
    let mut sig_tr = Vec::with_capacity(n_cells);
    let mut sig_t2 = Vec::with_capacity(n_cells);
    let mut d0 = Vec::with_capacity(n_cells);
    let mut d2 = Vec::with_capacity(n_cells);
    let mut sig_a = Vec::with_capacity(n_cells);
    let mut sig_s0_cells = Vec::with_capacity(n_cells);

    let s0_inner = std::sync::Arc::new(CsrMatrixF64 {
        n_rows: 1,
        n_cols: 1,
        indptr: vec![0, 1],
        indices: vec![0],
        values: vec![0.24],
    });
    let s0_outer = std::sync::Arc::new(CsrMatrixF64 {
        n_rows: 1,
        n_cols: 1,
        indptr: vec![0, 1],
        indices: vec![0],
        values: vec![0.30],
    });

    for &reg in regions {
        let (st, ss0, st2, dd0, dd2, s0_mat) = match reg {
            0 => (0.28, 0.24, 0.27, 1.35, 0.90, &s0_inner), // MOX inner core
            _ => (0.34, 0.30, 0.33, 1.15, 0.78, &s0_outer), // Blanket / outer zone
        };
        sig_t.push(st);
        sig_tr.push(1.0 / (3.0 * dd0));
        sig_t2.push(st2);
        d0.push(dd0);
        d2.push(dd2);
        sig_a.push(st - ss0);
        sig_s0_cells.push(std::sync::Arc::clone(s0_mat));
    }

    MacroXsField::from_cell_arrays(
        n_cells,
        1,
        0,
        atome_data::MacroXsArrays {
            sig_t,
            sig_tr,
            sig_t2,
            d0,
            d2,
            sig_a,
            nu_sig_f: vec![0.0; n_cells],
            kappa_prompt_sig_f: vec![0.0; n_cells],
            kappa_decay_sig_f: vec![0.0; n_cells],
            chi: vec![1.0; n_cells],
            chi_p: vec![1.0; n_cells],
            chi_d: Vec::new(),
            beta_i: Vec::new(),
            inv_vel: vec![1e-8; n_cells],
            sig_s0: sig_s0_cells,
        },
    )
    .unwrap_or_else(|_| MacroXsField::with_capacity(0, 0, 1, 0))
}
