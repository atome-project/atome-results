// SPDX-License-Identifier: MIT

//! Resumable `JEFF-3.3` + `TH`-closure uncertainty propagation through conformal Voronoi
//! pin-mesh cutouts (`pin-cutout-bench --uq-replicas N`).
//!
//! Uses the exact same 95-input sampling design (`bepu::steady::{nd_model, nd_inputs,
//! closure_params}` + `Scheme::Random`) as `bepu-hero` / `bepu-bench` at the same seed,
//! flushes each replica immediately to `m9_<cid>_uq_replicas.csv` for crash-safe `--uq-resume`,
//! and summarizes Wilks 95/95 intervals, solidus crossings, and Spearman rank drivers in
//! `m9_<cid>_uq_summary.csv` and `m9_<cid>_uq_report.txt`.

use std::collections::{BTreeSet, HashMap};
use std::fmt::Write as _;
use std::fs::{self, OpenOptions};
use std::io::Write as _;
use std::path::Path;
use std::time::Instant;

use atome_data::{
    CoreBoundaryInputs, CoreMap, EigenTol, FluxVec, Kelvin, KgPerS, NuclearDataBundle,
    Pascal, SfrRegionIndices,
};
use atome_kernel::cast::usize_to_f64;
use atome_mesh::{
    CutoutKind, GeometryEngine, HexSubdivision, HexZMesh, PinCutoutHexZMesh,
};
use atome_neutronics::{
    CmfdConfig, EigenConfig, FvmNeutronicsSolver, MeshSparsityPattern, SpatialPartition,
    TransportMode,
};
use atome_th::{
    ClosureScales, CoolantEos, GapModel, MoxFuelSpec, MultiChannelThModel, RadialMesh,
    SodiumFinkLeibowitz, SubchannelAssemblySolution, SubchannelAssemblySpec,
    SubchannelConfig, SubchannelGraph,
};
use atome_uq::{Design, Parameter, Scheme, stats};

use crate::backend::ComputeBackend;
use crate::benchmarks::pin_cutout::{
    CutoutPicardOut, M9RunParams, apply_closure_to_mox_spec,
    evaluate_tier2a_mox_subchannels, run_cutout_picard_loop, solve_tier1_coupled_step,
};
use crate::bepu::steady::{
    NdModel, SYNTHETIC_ND, closure_params, nd_inputs, nd_model, perturbed_bundle,
};

// - constants section                                                                - //
/// CSV header written to `m9_<cid>_uq_replicas.csv`.
const UQ_REPLICAS_HDR: &str = "replica,seed,k_t1,k_t3_hom,k_t3_het,dk_cutout_pcm,t2a_t_fuel_max_k,t3_hom_t_fuel_max_k,t3_het_t_fuel_max_k,delta_t_fuel_cutout_k,delta_t_fuel_geom_th_k,delta_t_fuel_het_xs_k,t2a_melt_margin_k,t3_melt_margin_k,t2a_t_clad_in_max_k,t3_t_clad_in_max_k,t2a_t_na_out_max_k,t3_t_na_out_max_k,wall_s";

// - context structures section                                                       - //
/// Prebuilt static geometry, reference warm-starts, and TH specs reused across all UQ replicas.
pub(crate) struct CutoutUqCtx<'a> {
    pub(crate) cid: &'a str,
    pub(crate) base_bundle: &'a NuclearDataBundle,
    pub(crate) map: &'a CoreMap,
    pub(crate) lut: SfrRegionIndices,
    pub(crate) params: M9RunParams,
    pub(crate) h_mesh: &'a HexZMesh,
    pub(crate) h_regs: &'a [usize],
    pub(crate) h_pattern: &'a MeshSparsityPattern,
    pub(crate) t1_warm_flux: &'a FluxVec,
    pub(crate) t1_warm_k: f64,
    pub(crate) t1_warm_t_eff: &'a [f64],
    pub(crate) t1_warm_t_na: &'a [f64],
    pub(crate) t1_warm_rho_na: &'a [f64],
    pub(crate) mesh: &'a PinCutoutHexZMesh,
    pub(crate) regs_3d: &'a [usize],
    pub(crate) pattern: &'a MeshSparsityPattern,
    pub(crate) partition: &'a SpatialPartition,
    pub(crate) cluster_sas: &'a [(usize, CutoutKind)],
    pub(crate) mox_graph: &'a SubchannelGraph,
    pub(crate) mox_specs_base: &'a HashMap<usize, SubchannelAssemblySpec>,
    pub(crate) dz_m: &'a [f64],
    pub(crate) pin_mesh: &'a RadialMesh,
    pub(crate) th_model_base: &'a MultiChannelThModel,
    pub(crate) t3_hom_warm: Option<(&'a FluxVec, f64)>,
    pub(crate) t3_het_warm: Option<(&'a FluxVec, f64)>,
    pub(crate) replicas: usize,
    pub(crate) seed: u64,
    pub(crate) resume: bool,
    pub(crate) full_ablation: bool,
    pub(crate) out_dir: &'a Path,
}

/// Completed row read back from or appended to `m9_<cid>_uq_replicas.csv`.
#[derive(Clone, Debug)]
struct UqReplicaRow {
    replica: usize,
    vals: [f64; 16],
}

// - helpers section                                                                  - //
/// Integrates volume-weighted nominal scalar flux `phi_0 = u_0 - 2 u_2` per energy group on `h_mesh`.
fn tier1_group_flux(h_mesh: &HexZMesh, flux: &FluxVec, ng: usize) -> Vec<f64> {
    let n_cells = h_mesh.num_cells();
    let vols = h_mesh.cell_volumes();
    let mut phi_g = vec![0.0_f64; ng];
    if flux.0.len() != 2 * n_cells * ng {
        return phi_g;
    }
    for (g, slot) in phi_g.iter_mut().enumerate() {
        let g_off = g * 2 * n_cells;
        let mut s = 0.0_f64;
        for (c, &vol) in vols.iter().enumerate() {
            let phi0 = (flux.0[g_off + 2 * c] - 2.0 * flux.0[g_off + 2 * c + 1]).max(0.0);
            s += vol * phi0;
        }
        *slot = s;
    }
    phi_g
}

/// Loads already-completed replica rows from `csv_path` when resuming.
fn load_completed_rows(
    csv_path: &Path,
) -> Result<(BTreeSet<usize>, Vec<UqReplicaRow>), String> {
    let mut seen = BTreeSet::new();
    let mut rows = Vec::new();
    if !csv_path.is_file() {
        return Ok((seen, rows));
    }
    let text = fs::read_to_string(csv_path)
        .map_err(|e| format!("read '{}': {e}", csv_path.display()))?;
    for line in text.lines().skip(1) {
        let trimmed = line.trim();
        if trimmed.is_empty() {
            continue;
        }
        let cols: Vec<&str> = trimmed.split(',').map(str::trim).collect();
        if cols.len() < 19 {
            continue;
        }
        let Ok(rep) = cols[0].parse::<usize>() else {
            continue;
        };
        if seen.contains(&rep) {
            continue;
        }
        let mut vals = [f64::NAN; 16];
        for (k, slot) in vals.iter_mut().enumerate() {
            *slot = cols[2 + k].parse::<f64>().unwrap_or(f64::NAN);
        }
        seen.insert(rep);
        rows.push(UqReplicaRow { replica: rep, vals });
    }
    Ok((seen, rows))
}

/// Computes `max(t_fuel_peak, t_clad_in_peak, t_na_out_max)` across MOX subchannel solutions.
fn max_sub_temps(sols: &HashMap<usize, SubchannelAssemblySolution>) -> (f64, f64, f64) {
    let (mut tf, mut tc, mut tn) = (0.0_f64, 0.0_f64, 0.0_f64);
    for s in sols.values() {
        tf = tf.max(s.t_fuel_peak_k);
        tc = tc.max(s.t_clad_in_peak_k);
        tn = tn.max(s.t_na_out_max_k);
    }
    (tf, tc, tn)
}

/// Clones `base` MOX subchannel specs and applies `cl` (`k_fuel`, `h_gap`).
fn scaled_mox_specs(
    base: &HashMap<usize, SubchannelAssemblySpec>,
    cl: ClosureScales,
) -> HashMap<usize, SubchannelAssemblySpec> {
    let mut out = HashMap::with_capacity(base.len());
    for (&k, v) in base {
        let mut s = v.clone();
        apply_closure_to_mox_spec(&mut s, cl);
        out.insert(k, s);
    }
    out
}

/// Writes `m9_<cid>_uq_summary.csv` and `m9_<cid>_uq_report.txt` from collected replica rows.
fn write_uq_summary(
    ctx: &CutoutUqCtx<'_>,
    input_names: &[String],
    inputs: &[Vec<f64>],
    rows: &[UqReplicaRow],
) -> Result<(), String> {
    const NAMES: [&str; 16] = [
        "k_t1",
        "k_t3_hom",
        "k_t3_het",
        "dk_cutout_pcm",
        "t2a_t_fuel_max_k",
        "t3_hom_t_fuel_max_k",
        "t3_het_t_fuel_max_k",
        "delta_t_fuel_cutout_k",
        "delta_t_fuel_geom_th_k",
        "delta_t_fuel_het_xs_k",
        "t2a_melt_margin_k",
        "t3_melt_margin_k",
        "t2a_t_clad_in_max_k",
        "t3_t_clad_in_max_k",
        "t2a_t_na_out_max_k",
        "t3_t_na_out_max_k",
    ];
    let mut ordered: Vec<&UqReplicaRow> = rows.iter().collect();
    ordered.sort_by_key(|r| r.replica);
    let mut csv = String::from(
        "output,n_replicas,seed,mean,std,lo1_95_95,hi1_95_95,lo2_95_95,hi2_95_95,top_driver_1,top_r_s_1,top_driver_2,top_r_s_2\n",
    );
    let mut rep = format!(
        "ATOME Pin-Cutout UQ Propagation Report [{}]\n==========================================\nReplicas: {} / {} | Seed: 0x{:08X} ({}) | Full ablation: {}\n\n",
        ctx.cid,
        ordered.len(),
        ctx.replicas,
        ctx.seed,
        ctx.seed,
        ctx.full_ablation
    );
    for (col_idx, &out_name) in NAMES.iter().enumerate() {
        let vals: Vec<f64> = ordered
            .iter()
            .map(|r| r.vals[col_idx])
            .filter(|v| v.is_finite())
            .collect();
        if vals.len() < 2 {
            continue;
        }
        let m = stats::moments(&vals);
        let w1 = stats::wilks_95_95(&vals);
        let w2 = stats::wilks_two_sided_95_95(&vals);
        // Align inputs to finite rows of this output for Spearman ranking.
        let mut drivers: Vec<(&str, f64)> = Vec::new();
        for (j, inp_name) in input_names.iter().enumerate() {
            let mut xs = Vec::with_capacity(vals.len());
            let mut ys = Vec::with_capacity(vals.len());
            for r in &ordered {
                let y = r.vals[col_idx];
                if y.is_finite()
                    && let Some(x_row) = inputs.get(r.replica)
                    && let Some(&x) = x_row.get(j)
                    && x.is_finite()
                {
                    xs.push(x);
                    ys.push(y);
                }
            }
            if xs.len() >= 3 {
                let rs = stats::spearman(&xs, &ys);
                if rs.is_finite() {
                    drivers.push((inp_name.as_str(), rs));
                }
            }
        }
        drivers.sort_by(|a, b| b.1.abs().total_cmp(&a.1.abs()));
        let (d1, r1) = drivers.first().copied().unwrap_or(("NA", f64::NAN));
        let (d2, r2) = drivers.get(1).copied().unwrap_or(("NA", f64::NAN));
        let fmt_opt =
            |o: Option<f64>| o.map_or_else(|| "NA".to_owned(), |v| format!("{v:.6e}"));
        let _ = writeln!(
            csv,
            "{out_name},{},{},{:.8e},{:.8e},{},{},{},{},{d1},{r1:.4},{d2},{r2:.4}",
            vals.len(),
            ctx.seed,
            m.mean,
            m.std,
            fmt_opt(w1.lower),
            fmt_opt(w1.upper),
            fmt_opt(w2.lower),
            fmt_opt(w2.upper),
        );
        let _ = writeln!(
            rep,
            "[{out_name}] n={} mean={:.4} std={:.4} | 1s=[{}, {}] | 2s=[{}, {}] | top={d1}({r1:+.3}), {d2}({r2:+.3})",
            vals.len(),
            m.mean,
            m.std,
            fmt_opt(w1.lower),
            fmt_opt(w1.upper),
            fmt_opt(w2.lower),
            fmt_opt(w2.upper),
        );
    }
    let cross_t2a = ordered.iter().filter(|r| r.vals[10] < 0.0).count();
    let cross_t3 = ordered.iter().filter(|r| r.vals[11] < 0.0).count();
    let _ = writeln!(
        rep,
        "\nSolidus crossings: Tier2a={cross_t2a}/{} | Tier3={cross_t3}/{}\n",
        ordered.len(),
        ordered.len()
    );
    fs::write(
        ctx.out_dir.join(format!("m9_{}_uq_summary.csv", ctx.cid)),
        csv,
    )
    .map_err(|e| format!("write uq_summary.csv: {e}"))?;
    fs::write(
        ctx.out_dir.join(format!("m9_{}_uq_report.txt", ctx.cid)),
        rep,
    )
    .map_err(|e| format!("write uq_report.txt: {e}"))?;
    Ok(())
}

// - main driver section                                                              - //
/// Executes resumable `JEFF-3.3` + `TH`-closure UQ propagation on one cutout cluster.
///
/// # Errors
/// Returns `Err(String)` if sampling, bundle perturbation, eigensolve, TH solve, or I/O fails.
#[allow(
    clippy::too_many_lines,
    reason = "sequential warm-started replica driver with immediate CSV flush and resume"
)]
pub(crate) fn run_cluster_uq(
    ctx: &CutoutUqCtx<'_>,
    backend: &mut ComputeBackend,
) -> Result<(), String> {
    let ng = ctx.base_bundle.manifest().num_groups;
    let model = nd_model(ctx.base_bundle, ctx.replicas, ctx.seed)?;
    let n_synth = match &model {
        NdModel::Synthetic(list) => list.len(),
        NdModel::Covariance(_) => 0,
    };
    let mut params_uq: Vec<Parameter> = match &model {
        NdModel::Synthetic(list) => list
            .iter()
            .map(|(l, z, mt)| {
                let sigma = SYNTHETIC_ND
                    .iter()
                    .find(|(_, zz, mm, _)| zz == z && mm == mt)
                    .map_or(0.0, |x| x.3);
                Parameter::new(l, sigma)
            })
            .collect(),
        NdModel::Covariance(_) => Vec::new(),
    };
    let cl_params = closure_params();
    let n_cl = cl_params.len();
    params_uq.extend(cl_params.iter().cloned());
    let design = Design::new(ctx.seed, ctx.replicas, params_uq, Scheme::Random);
    let sampled = design.multipliers().map_err(|e| e.to_string())?;
    let phi_g = tier1_group_flux(ctx.h_mesh, ctx.t1_warm_flux, ng);
    let (mut input_names, mut inputs, edits) =
        nd_inputs(ctx.base_bundle, &model, ng, &phi_g, &sampled);
    let closures: Vec<ClosureScales> = sampled
        .iter()
        .map(|m| {
            let c = &m[n_synth..n_synth + n_cl];
            ClosureScales {
                k_fuel: c[0],
                h_gap: c[1],
                h_conv: c[2],
                friction: c[3],
            }
        })
        .collect();
    input_names.extend(cl_params.into_iter().map(|p| p.name));
    for (row, m) in inputs.iter_mut().zip(&sampled) {
        row.extend_from_slice(&m[n_synth..n_synth + n_cl]);
    }

    let csv_path = ctx.out_dir.join(format!("m9_{}_uq_replicas.csv", ctx.cid));
    let (seen, mut rows) = if ctx.resume {
        load_completed_rows(&csv_path)?
    } else {
        (BTreeSet::new(), Vec::new())
    };
    if !ctx.resume || !csv_path.is_file() {
        fs::write(&csv_path, format!("{UQ_REPLICAS_HDR}\n"))
            .map_err(|e| format!("create '{}': {e}", csv_path.display()))?;
    }
    let mut csv_file = OpenOptions::new()
        .create(true)
        .append(true)
        .open(&csv_path)
        .map_err(|e| format!("open '{}': {e}", csv_path.display()))?;

    let solidus = MoxFuelSpec::oxide_sfr_inner()
        .solidus_temp()
        .map_err(|e| format!("MOX solidus: {e:?}"))?
        .get();
    let rep_tol = EigenTol {
        k_tol: ctx.params.tol.k_tol.max(1.0e-8),
        flux_tol: ctx.params.tol.flux_tol.max(1.0e-7),
        fiss_tol: ctx.params.tol.fiss_tol.max(1.0e-8),
        inner_floor: ctx.params.tol.inner_floor.max(1.0e-9),
    };
    let rep_params = M9RunParams {
        nz: ctx.params.nz,
        bg_subdiv: ctx.params.bg_subdiv,
        pin_shells: ctx.params.pin_shells,
        tol: rep_tol,
        max_picard: ctx.params.max_picard.min(4),
        t_conv_tol_k: ctx.params.t_conv_tol_k.max(0.25),
    };
    let neut = FvmNeutronicsSolver::new(
        TransportMode::TransportSp3,
        EigenConfig {
            precond: backend.precond_kind(),
            ..EigenConfig::default()
        },
    );
    let cmfd_cfg = CmfdConfig::default();
    let t1_cmfd = CmfdConfig {
        spatial_block: ctx.h_mesh.base_2d().cells_per_hex(),
        ..CmfdConfig::default()
    };
    let bc = CoreBoundaryInputs {
        t_in: vec![Kelvin::new(668.15); ctx.map.assemblies.len()],
        mdot_core: KgPerS::new(16_400.0),
        p_out: Pascal::new(2.0e5),
        z_cr: vec![0.0; 2],
    };

    let _ = (
        ctx.h_mesh.num_cells(),
        ctx.mesh.num_cells(),
        matches!(ctx.params.bg_subdiv, HexSubdivision::Hex1),
        GapModel::default(),
        usize_to_f64(0),
    );
    println!(
        "[pin-cutout-uq {}] seed=0x{:08X} replicas={} already_done={} full_ablation={}",
        ctx.cid,
        ctx.seed,
        ctx.replicas,
        seen.len(),
        ctx.full_ablation
    );

    for r in 0..ctx.replicas {
        if seen.contains(&r) {
            continue;
        }
        let t_r = Instant::now();
        let cl = closures[r];
        let b_r = perturbed_bundle(ctx.base_bundle, &edits[r])?;
        let th_r = ctx
            .th_model_base
            .clone()
            .with_closure_scales(cl)
            .map_err(|e| format!("uq th closures r={r}: {e:?}"))?;
        let mox_specs_r = scaled_mox_specs(ctx.mox_specs_base, cl);
        let mut sub_cfg_r = SubchannelConfig::default();
        sub_cfg_r.pin_cfg.check_melt = false;
        sub_cfg_r.h_conv_scale = cl.h_conv;

        // A1: Tier 1 coupled hot-TH + Tier 2a form-factor subchannel TH.
        let (k_t1, _t1_flux, t1_p_nodes, t1_th) = solve_tier1_coupled_step(
            &b_r,
            ctx.lut,
            ctx.h_mesh,
            ctx.h_regs,
            ctx.h_pattern,
            &neut,
            &t1_cmfd,
            &rep_params,
            &th_r,
            &bc,
            (ctx.t1_warm_flux, ctx.t1_warm_k),
            (ctx.t1_warm_t_eff, ctx.t1_warm_t_na, ctx.t1_warm_rho_na),
            backend,
        )?;
        let t2a_sols = evaluate_tier2a_mox_subchannels(
            ctx.map,
            &b_r,
            &t1_p_nodes,
            &t1_th,
            ctx.cluster_sas,
            ctx.mox_graph,
            &mox_specs_r,
            &sub_cfg_r,
            ctx.h_mesh.nz(),
        )?;
        let (t2a_tf, t2a_tc, t2a_tn) = max_sub_temps(&t2a_sols);
        let t_eff_sa: Vec<f64> = t1_th.t_eff.iter().map(|t| t.get()).collect();
        let t_na_sa: Vec<f64> = t1_th.t_na.iter().map(|t| t.get()).collect();
        let rho_na_sa: Vec<f64> = t1_th
            .t_na
            .iter()
            .map(|t| SodiumFinkLeibowitz.density(*t, bc.p_out).unwrap_or(865.0))
            .collect();
        backend.release_sp3_cache();

        // Optional A2c: Tier 3 Homog-XS coupled direct TH Picard.
        let (k_t3_hom, t3_hom_tf) = if ctx.full_ablation {
            let p_hom: CutoutPicardOut = run_cutout_picard_loop(
                &b_r,
                ctx.lut,
                ctx.mesh,
                ctx.regs_3d,
                ctx.pattern,
                ctx.partition,
                &neut,
                &cmfd_cfg,
                &rep_params,
                false,
                (&t_eff_sa, &t_na_sa, &rho_na_sa),
                ctx.t3_hom_warm,
                &th_r,
                &bc,
                ctx.cluster_sas,
                ctx.mox_graph,
                &mox_specs_r,
                &sub_cfg_r,
                backend,
            )?;
            let (tf, _, _) = max_sub_temps(&p_hom.mox_sols);
            backend.release_sp3_cache();
            (p_hom.keff, tf)
        } else {
            (f64::NAN, f64::NAN)
        };

        // A4: Tier 3 Het-XS coupled direct TH Picard.
        let p_het: CutoutPicardOut = run_cutout_picard_loop(
            &b_r,
            ctx.lut,
            ctx.mesh,
            ctx.regs_3d,
            ctx.pattern,
            ctx.partition,
            &neut,
            &cmfd_cfg,
            &rep_params,
            true,
            (&t_eff_sa, &t_na_sa, &rho_na_sa),
            ctx.t3_het_warm,
            &th_r,
            &bc,
            ctx.cluster_sas,
            ctx.mox_graph,
            &mox_specs_r,
            &sub_cfg_r,
            backend,
        )?;
        let (t3_tf, t3_tc, t3_tn) = max_sub_temps(&p_het.mox_sols);
        backend.release_sp3_cache();

        let _ = (ctx.dz_m.len(), ctx.pin_mesh.geom.n_radial());
        let dk_cutout_pcm = (p_het.keff - k_t1) * 1.0e5;
        let dt_cutout = t3_tf - t2a_tf;
        let dt_geom_th = if t3_hom_tf.is_finite() {
            t3_hom_tf - t2a_tf
        } else {
            f64::NAN
        };
        let dt_het_xs = if t3_hom_tf.is_finite() {
            t3_tf - t3_hom_tf
        } else {
            f64::NAN
        };
        let mm_t2a = solidus - t2a_tf;
        let mm_t3 = solidus - t3_tf;
        let dt_s = t_r.elapsed().as_secs_f64();

        let vals = [
            k_t1,
            k_t3_hom,
            p_het.keff,
            dk_cutout_pcm,
            t2a_tf,
            t3_hom_tf,
            t3_tf,
            dt_cutout,
            dt_geom_th,
            dt_het_xs,
            mm_t2a,
            mm_t3,
            t2a_tc,
            t3_tc,
            t2a_tn,
            t3_tn,
        ];
        writeln!(
            csv_file,
            "{r},{},{k_t1:.8},{k_t3_hom:.8},{:.8},{dk_cutout_pcm:.3},{t2a_tf:.3},{t3_hom_tf:.3},{t3_tf:.3},{dt_cutout:.3},{dt_geom_th:.3},{dt_het_xs:.3},{mm_t2a:.3},{mm_t3:.3},{t2a_tc:.3},{t3_tc:.3},{t2a_tn:.3},{t3_tn:.3},{dt_s:.3}",
            ctx.seed, p_het.keff
        )
        .map_err(|e| format!("write uq row {r}: {e}"))?;
        csv_file
            .flush()
            .map_err(|e| format!("flush uq row {r}: {e}"))?;
        println!(
            "[pin-cutout-uq {}] r={r:02}/{} k_t1={k_t1:.6} k_t3={:.6} dT_cutout={dt_cutout:+.1}K mm_t2a={mm_t2a:+.1}K mm_t3={mm_t3:+.1}K ({dt_s:.1}s)",
            ctx.cid, ctx.replicas, p_het.keff
        );
        rows.push(UqReplicaRow { replica: r, vals });
    }
    write_uq_summary(ctx, &input_names, &inputs, &rows)
}
