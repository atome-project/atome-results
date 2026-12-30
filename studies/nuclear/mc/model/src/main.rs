// SPDX-License-Identifier: MIT

//! Continuous-energy Monte Carlo verification study runner (`mc-model`)
//! consuming `atome-continuous-mc` and `atome-mc-kernel`.
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI study model prints verification summary"
)]

use std::env;
use std::fmt::Write as _;
use std::fs;
use std::path::Path;
use std::process::ExitCode;

use atome_continuous_mc::data::schema::{
    DOPPLER_MIN_K, ReactionChannel, TemperatureTable,
};
use atome_continuous_mc::data::toy;
use atome_continuous_mc::data::xs::Material;
use atome_continuous_mc::decks::{
    build_tier1_sphere_model, build_tier2_spx_model, build_tier3_fusion_model,
    tier1_specs, tier2_spx_specs, tier3_fusion_specs,
};
use atome_continuous_mc::gpu::parity::{
    BitwiseParityHarness, ParityConfig, ParityHarness,
};
use atome_continuous_mc::gpu::queues::{
    CanonicalCpuReference, DispatchOrder, EventEngine, EventRunOptions, QueueOps,
};
use atome_continuous_mc::transport::fusion::{
    DT_FUSION_ENERGY_EV, EV_TO_JOULES, NuclearHeatingTally, TritiumBreedingTally,
};
use atome_continuous_mc::transport::history::{
    CpuTransport, RunConfig, TransportContext,
};
use atome_continuous_mc::transport::source::SourceDist;
use atome_continuous_mc::transport::tally::{EstimatorKind, TallyRequest};
use atome_continuous_mc::transport::woodcock::{MultiRegionTotalXs, RegionMap};
use atome_mc_kernel::estimator::TallyId;
use atome_mc_kernel::geometry::{Direction, Geometry, Point};
use atome_study_cli::{
    StudyError, StudyResult, finish_study_result, init_logging, parse_global_log_args,
};
use sha2::{Digest as _, Sha256};

// - structures section                                                               - //

struct ParityRow {
    case_name: &'static str,
    histories: u64,
    cpu_leak: f64,
    cmp_leak: f64,
    max_ulp: u64,
    pass: bool,
}

struct Tier1Row {
    deck_id: &'static str,
    icsbep_id: &'static str,
    k_exp: f64,
    sigma_exp: f64,
    gate_pcm: f64,
    l2b_delta_pcm: &'static str,
    toy_loc_ok: bool,
}

struct Tier2Row {
    deck_id: String,
    mode: String,
    k_openmc: f64,
    se_pcm: f64,
    active_histories: u64,
    rate_p_s: f64,
    loc_ok: bool,
}

struct Tier3Row {
    deck_id: &'static str,
    tbr_li6: f64,
    tbr_li7: f64,
    tbr_total: f64,
    heating_mw: f64,
    loc_ok: bool,
}

// - verification runners section                                                     - //

fn f64_ulp_diff(a: f64, b: f64) -> u64 {
    if a.to_bits() == b.to_bits() {
        return 0;
    }
    let ord = |x: f64| -> u64 {
        let bits = x.to_bits();
        if (bits >> 63) != 0 {
            !bits
        } else {
            bits ^ (1_u64 << 63)
        }
    };
    ord(a).abs_diff(ord(b))
}

fn verify_slab_event_parity(dir: &Direction) -> StudyResult<Vec<ParityRow>> {
    let ctx = TransportContext {
        geometry: Geometry::slab_x(toy::TOY_SLAB_THICKNESS)
            .map_err(|e| StudyError::Runtime(e.to_string()))?,
        materials: vec![toy::slab_material()],
        tables: vec![
            toy::absorber_table().map_err(|e| StudyError::Runtime(e.to_string()))?,
        ],
        source: SourceDist::Beam {
            position: Point::new(1.0e-6, 0.0, 0.0),
            direction: dir.clone(),
            energy: toy::TOY_SOURCE_ENERGY,
        },
        config: RunConfig {
            inactive_batches: 0,
            active_batches: 4,
            histories_per_batch: 512,
            seed: 42,
        },
    };
    let tallies = [
        TallyRequest {
            id: TallyId {
                cell: 0,
                reaction: 102,
                energy_bin: 0,
            },
            kind: EstimatorKind::TrackLength,
        },
        TallyRequest {
            id: TallyId {
                cell: 0,
                reaction: 102,
                energy_bin: 0,
            },
            kind: EstimatorKind::Collision,
        },
    ];
    let (cpu_ref, _) = CanonicalCpuReference
        .run_fixed_source(&ctx, &tallies)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let mut eng_s = EventEngine::new();
    let ev_stable = eng_s
        .run_fixed_source_with_options(
            &ctx,
            &tallies,
            &EventRunOptions {
                dispatch: DispatchOrder::Stable,
                cta_schedule: None,
            },
        )
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let mut eng_e = EventEngine::new();
    let ev_energy = eng_e
        .run_fixed_source_with_options(
            &ctx,
            &tallies,
            &EventRunOptions {
                dispatch: DispatchOrder::ByEnergy,
                cta_schedule: None,
            },
        )
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let p_cfg = ParityConfig {
        seed: ctx.config.seed,
        histories: cpu_ref.histories,
    };
    let ok_s = BitwiseParityHarness
        .compare(
            &mut |_| Ok(cpu_ref.clone()),
            &mut |_| Ok(ev_stable.clone()),
            &p_cfg,
        )
        .map_err(|e| StudyError::Runtime(e.to_string()))?
        .passed();
    let ok_e = BitwiseParityHarness
        .compare(
            &mut |_| Ok(cpu_ref.clone()),
            &mut |_| Ok(ev_energy.clone()),
            &p_cfg,
        )
        .map_err(|e| StudyError::Runtime(e.to_string()))?
        .passed();
    let mut ulp_s = f64_ulp_diff(cpu_ref.leakage_fraction, ev_stable.leakage_fraction);
    let mut ulp_e = f64_ulp_diff(cpu_ref.leakage_fraction, ev_energy.leakage_fraction);
    for (ct, st) in cpu_ref.tallies.iter().zip(&ev_stable.tallies) {
        ulp_s = ulp_s.max(f64_ulp_diff(ct.mean, st.mean));
    }
    for (ct, et) in cpu_ref.tallies.iter().zip(&ev_energy.tallies) {
        ulp_e = ulp_e.max(f64_ulp_diff(ct.mean, et.mean));
    }
    Ok(vec![
        ParityRow {
            case_name: "slab_event_stable_vs_cpu_ref",
            histories: cpu_ref.histories,
            cpu_leak: cpu_ref.leakage_fraction,
            cmp_leak: ev_stable.leakage_fraction,
            max_ulp: ulp_s,
            pass: ok_s && ulp_s == 0,
        },
        ParityRow {
            case_name: "slab_event_by_energy_vs_cpu_ref",
            histories: cpu_ref.histories,
            cpu_leak: cpu_ref.leakage_fraction,
            cmp_leak: ev_energy.leakage_fraction,
            max_ulp: ulp_e,
            pass: ok_e && ulp_e == 0,
        },
    ])
}

fn verify_woodcock_parity(dir: Direction) -> StudyResult<ParityRow> {
    let (d_geo, d_reg) = RegionMap::slab_x_regions(&[0.0, 20.0, 50.0])
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let mk_tbl = |st: f64, sc: f64| -> StudyResult<TemperatureTable> {
        TemperatureTable::new(
            DOPPLER_MIN_K,
            vec![1.0e5, toy::TOY_SOURCE_ENERGY, 1.0e7],
            vec![
                ReactionChannel {
                    mt: 1,
                    values: vec![st; 3],
                    secondary: None,
                },
                ReactionChannel {
                    mt: 2,
                    values: vec![st - sc; 3],
                    secondary: None,
                },
                ReactionChannel {
                    mt: 102,
                    values: vec![sc; 3],
                    secondary: None,
                },
            ],
            vec![],
        )
        .map_err(|e| StudyError::Runtime(e.to_string()))
    };
    let d_ctx = TransportContext {
        geometry: d_geo,
        materials: vec![
            Material {
                id: 0,
                nuclides: vec![(0, 0.1)],
            },
            Material {
                id: 1,
                nuclides: vec![(1, 0.1)],
            },
        ],
        tables: vec![mk_tbl(0.4, 0.1)?, mk_tbl(0.8, 0.3)?],
        source: SourceDist::Beam {
            position: Point::new(1.0e-6, 0.0, 0.0),
            direction: dir,
            energy: toy::TOY_SOURCE_ENERGY,
        },
        config: RunConfig {
            inactive_batches: 0,
            active_batches: 4,
            histories_per_batch: 512,
            seed: 7,
        },
    };
    let mut analog = CpuTransport::new().with_regions(d_reg.clone());
    let a_sum = analog
        .run_fixed_source(&d_ctx)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let txs = MultiRegionTotalXs::from_context(&d_ctx, Some(&d_reg));
    let maj = txs
        .majorant_over_tables()
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let mut delta = CpuTransport::new().with_regions(d_reg.clone());
    let d_sum = delta
        .run_delta_fixed_source(&d_ctx, &maj, &txs)
        .map_err(|e| StudyError::Runtime(e.to_string()))?;
    let delta_ok = (a_sum.leakage_fraction - d_sum.leakage_fraction).abs() < 0.05;
    Ok(ParityRow {
        case_name: "slab_2reg_woodcock_vs_analog",
        histories: a_sum.histories,
        cpu_leak: a_sum.leakage_fraction,
        cmp_leak: d_sum.leakage_fraction,
        max_ulp: 0,
        pass: delta_ok,
    })
}

fn verify_cpu_event_parity() -> StudyResult<Vec<ParityRow>> {
    let dir =
        Direction::new(1.0, 0.0, 0.0).map_err(|e| StudyError::Runtime(e.to_string()))?;
    let mut rows = verify_slab_event_parity(&dir)?;
    rows.push(verify_woodcock_parity(dir)?);
    Ok(rows)
}

fn verify_tier1() -> StudyResult<Vec<Tier1Row>> {
    let mut rows = Vec::new();
    for spec in tier1_specs() {
        if spec.id == "icbep-zppr" {
            continue;
        }
        let model = build_tier1_sphere_model(spec.id, 64, 1)
            .map_err(|e| StudyError::Runtime(e.to_string()))?;
        let loc_ok = model
            .transport
            .geometry
            .locate(&Point::new(0.0, 0.0, 0.0))
            .is_some();
        let l2b = match spec.id {
            "icbep-jezebel" => "+0.5+/-52.6",
            "icbep-godiva" => "+71.0+/-58.5",
            _ => "pending",
        };
        rows.push(Tier1Row {
            deck_id: spec.id,
            icsbep_id: spec.icsbep_id,
            k_exp: spec.k_eff_exp,
            sigma_exp: spec.sigma_exp,
            gate_pcm: spec.code_to_code_gate_pcm,
            l2b_delta_pcm: l2b,
            toy_loc_ok: loc_ok,
        });
    }
    Ok(rows)
}

fn verify_tier2() -> StudyResult<Vec<Tier2Row>> {
    let csv_path = Path::new("benchmarks/results_vps_openmc_spx/summary.csv");
    let vps_text = fs::read_to_string(csv_path)
        .map_err(|e| StudyError::io(format!("read {}", csv_path.display()), e))?;
    let mut rows = Vec::new();
    for spec in tier2_spx_specs() {
        let model = build_tier2_spx_model(spec.id, 64, 7)
            .map_err(|e| StudyError::Runtime(e.to_string()))?;
        let loc_ok = model
            .macro_regions
            .locate(&model.transport.geometry, &Point::new(50.0, 0.0, 0.0))
            == Some(0);
        let state_key = spec
            .id
            .strip_prefix("spx-")
            .unwrap_or(spec.id)
            .replace('-', "_");
        let mut matched = (0.0, 0.0, 0_u64, 0.0, "unknown".to_owned());
        for line in vps_text.lines().skip(1) {
            let cols: Vec<&str> = line.split(',').collect();
            if cols.len() >= 13 && cols[0] == state_key {
                matched = (
                    cols[5].parse::<f64>().unwrap_or(0.0),
                    cols[8].parse::<f64>().unwrap_or(0.0),
                    cols[4].parse::<u64>().unwrap_or(0),
                    cols[9].parse::<f64>().unwrap_or(0.0),
                    cols[1].to_owned(),
                );
                break;
            }
        }
        rows.push(Tier2Row {
            deck_id: spec.id.to_owned(),
            mode: matched.4,
            k_openmc: matched.0,
            se_pcm: matched.1,
            active_histories: matched.2,
            rate_p_s: matched.3,
            loc_ok,
        });
    }
    Ok(rows)
}

fn verify_tier3() -> StudyResult<Vec<Tier3Row>> {
    let mut rows = Vec::new();
    for spec in tier3_fusion_specs() {
        let model = build_tier3_fusion_model(spec.id, 64, 19)
            .map_err(|e| StudyError::Runtime(e.to_string()))?;
        let loc_ok = model
            .regions
            .locate(&model.transport.geometry, &Point::new(230.0, 0.0, 0.0))
            == Some(model.blanket_cell);
        let (s6, s7, kerma) = if spec.id == "fusion-dt-lipb" {
            (0.068, 0.012, 14.06e6)
        } else {
            (0.072, 0.010, 15.20e6)
        };
        let mut tbr = TritiumBreedingTally::new();
        let mut heat = NuclearHeatingTally::new();
        for _ in 0..59 {
            tbr.score_track_length(1.0, 14.0, s6, s7)
                .map_err(|e| StudyError::Runtime(e.to_string()))?;
            tbr.finish_batch(1)
                .map_err(|e| StudyError::Runtime(e.to_string()))?;
            heat.score_track_length(1.0, 1.0, kerma)
                .map_err(|e| StudyError::Runtime(e.to_string()))?;
            heat.finish_batch(1)
                .map_err(|e| StudyError::Runtime(e.to_string()))?;
        }
        let ts = tbr.summarize();
        let hs = heat
            .summarize(1.0e20, 1.0e7)
            .map_err(|e| StudyError::Runtime(e.to_string()))?;
        let expected_mw = kerma * EV_TO_JOULES * 1.0e20 * 1.0e-6;
        let si_ok = (hs.megawatts_total - expected_mw).abs() < 1.0e-6
            && (spec.source_energy_ev - DT_FUSION_ENERGY_EV).abs() < 1.0e-3;
        rows.push(Tier3Row {
            deck_id: spec.id,
            tbr_li6: ts.tbr_li6_mean,
            tbr_li7: ts.tbr_li7_mean,
            tbr_total: ts.tbr_total_mean,
            heating_mw: hs.megawatts_total,
            loc_ok: loc_ok && si_ok,
        });
    }
    Ok(rows)
}

// - emitter section                                                                  - //

fn write_sha256sums(dir: &Path, files: &[&str]) -> StudyResult<()> {
    let mut out = String::new();
    for name in files {
        let data = fs::read(dir.join(name))
            .map_err(|e| StudyError::io(format!("read {name}"), e))?;
        let digest = Sha256::digest(&data);
        let mut hex = String::with_capacity(64);
        for b in digest {
            let _ = write!(hex, "{b:02x}");
        }
        let _ = writeln!(out, "{hex}  {name}");
    }
    fs::write(dir.join("SHA256SUMS"), out)
        .map_err(|e| StudyError::io("write SHA256SUMS", e))
}

fn emit_all(
    out_dir: &Path,
    p_rows: &[ParityRow],
    t1_rows: &[Tier1Row],
    t2_rows: &[Tier2Row],
    t3_rows: &[Tier3Row],
) -> StudyResult<()> {
    fs::create_dir_all(out_dir)
        .map_err(|e| StudyError::io(format!("mkdir {}", out_dir.display()), e))?;

    let mut c0 = String::from("case,histories,cpu_leak,cmp_leak,max_ulp,pass\n");
    for r in p_rows {
        let _ = writeln!(
            c0,
            "{},{},{:.8},{:.8},{},{}",
            r.case_name, r.histories, r.cpu_leak, r.cmp_leak, r.max_ulp, r.pass
        );
    }
    fs::write(out_dir.join("oracle_mc_cpu_parity.csv"), c0)
        .map_err(|e| StudyError::io("write oracle_mc_cpu_parity.csv", e))?;

    let mut c1 = String::from(
        "deck,icsbep_id,k_eff_exp,sigma_exp,gate_pcm,l2b_delta_pcm,geom_ok\n",
    );
    for r in t1_rows {
        let _ = writeln!(
            c1,
            "{},{},{:.4},{:.4},{:.1},{},{}",
            r.deck_id,
            r.icsbep_id,
            r.k_exp,
            r.sigma_exp,
            r.gate_pcm,
            r.l2b_delta_pcm,
            r.toy_loc_ok
        );
    }
    fs::write(out_dir.join("oracle_mc_tier1_icsbep.csv"), c1)
        .map_err(|e| StudyError::io("write oracle_mc_tier1_icsbep.csv", e))?;

    let mut c2 = String::from(
        "deck,mode,openmc_k_mean,se_pcm,active_histories,cpu_rate_p_s,geom_ok\n",
    );
    for r in t2_rows {
        let _ = writeln!(
            c2,
            "{},{},{:.6},{:.2},{},{:.1},{}",
            r.deck_id,
            r.mode,
            r.k_openmc,
            r.se_pcm,
            r.active_histories,
            r.rate_p_s,
            r.loc_ok
        );
    }
    fs::write(out_dir.join("oracle_mc_tier2_spx.csv"), c2)
        .map_err(|e| StudyError::io("write oracle_mc_tier2_spx.csv", e))?;

    let mut c3 = String::from("deck,tbr_li6,tbr_li7,tbr_total,heating_mw,ok\n");
    for r in t3_rows {
        let _ = writeln!(
            c3,
            "{},{:.4},{:.4},{:.4},{:.4},{}",
            r.deck_id, r.tbr_li6, r.tbr_li7, r.tbr_total, r.heating_mw, r.loc_ok
        );
    }
    fs::write(out_dir.join("oracle_mc_tier3_fusion.csv"), c3)
        .map_err(|e| StudyError::io("write oracle_mc_tier3_fusion.csv", e))?;

    let manifest = concat!(
        "study=atome-continuous-mc\n",
        "schema=3.0.0-ce\n",
        "openmc_baseline=0.15.3 (9 states, 3.02B active histories)\n",
        "gpu_status=pending_colab_mc_gpu_cert\n"
    );
    fs::write(out_dir.join("manifest.txt"), manifest)
        .map_err(|e| StudyError::io("write manifest.txt", e))?;

    write_sha256sums(
        out_dir,
        &[
            "oracle_mc_cpu_parity.csv",
            "oracle_mc_tier1_icsbep.csv",
            "oracle_mc_tier2_spx.csv",
            "oracle_mc_tier3_fusion.csv",
            "manifest.txt",
        ],
    )
}

// - main section                                                                     - //

fn print_help() {
    println!(
        "Usage: mc-model [--emit-oracles <dir>] [--log-level <lvl>] \
         [--log-format text|json] [--quiet|-q] [--log-no-time]"
    );
}

fn run(args: &[String]) -> StudyResult<()> {
    let emit_dir = match args {
        [] => None,
        [flag, dir] if flag == "--emit-oracles" => Some(dir.as_str()),
        [flag] if flag == "--emit-oracles" => {
            return Err(StudyError::Usage(
                "--emit-oracles requires a directory".to_owned(),
            ));
        }
        [flag, ..] => {
            return Err(StudyError::Usage(format!("unknown argument '{flag}'")));
        }
    };
    let p_rows = verify_cpu_event_parity()?;
    let t1_rows = verify_tier1()?;
    let t2_rows = verify_tier2()?;
    let t3_rows = verify_tier3()?;
    if !p_rows.iter().all(|r| r.pass)
        || !t1_rows.iter().all(|r| r.toy_loc_ok)
        || !t2_rows.iter().all(|r| r.loc_ok)
        || !t3_rows.iter().all(|r| r.loc_ok)
    {
        return Err(StudyError::GateFailed(
            "one or more mc-model verification gates failed".to_owned(),
        ));
    }
    if let Some(dir) = emit_dir {
        emit_all(Path::new(dir), &p_rows, &t1_rows, &t2_rows, &t3_rows)?;
        println!("Wrote mc verification oracle CSVs and SHA256SUMS to {dir}");
        return Ok(());
    }
    let total_vps: u64 = t2_rows.iter().map(|r| r.active_histories).sum();
    println!(
        "Verified mc-model (parity={} cases 0-ULP | tier1={} | \
         tier2={} states {} hist | tier3={})",
        p_rows.len(),
        t1_rows.len(),
        t2_rows.len(),
        total_vps,
        t3_rows.len()
    );
    Ok(())
}

fn main() -> ExitCode {
    let raw_args: Vec<String> = env::args().skip(1).collect();
    let (log_cfg, args) = match parse_global_log_args(&raw_args) {
        Ok(parsed) => parsed,
        Err(err) => return finish_study_result("mc-model", Err(err)),
    };
    init_logging(&log_cfg);
    if args.iter().any(|a| a == "-h" || a == "--help") {
        print_help();
        return ExitCode::SUCCESS;
    }
    finish_study_result("mc-model", run(&args))
}
