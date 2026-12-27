// SPDX-License-Identifier: MIT

//! Multi-population N-body galaxy study runner consuming `atome-astro`.
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary reports conservation and rotation-curve summary"
)]

use std::env;
use std::fmt::Write as _;
use std::fs;
use std::path::Path;

// - main section                                                                     - //

fn write_visual_csvs(
    out_dir: &Path,
    cfg: &galaxy_nbody_model::GalaxyStudyConfig,
) -> Result<(), String> {
    let (parity, spiral, merger, curve) = galaxy_nbody_model::run_visual_summary(cfg)?;
    let mut cons = String::from(
        "scenario,solver,n_particles,steps,e0,ef,rel_energy_drift,virial_ratio,\
         momentum_drift,energy_bits,pos0_bits\n",
    );
    for (name, solver, m) in [
        ("parity_cluster", "direct", parity),
        ("isolated_spiral", "tree", spiral),
        ("major_merger", "tree", merger),
    ] {
        let _ = writeln!(
            cons,
            "{name},{solver},{},{},{:.9e},{:.9e},{:+.3e},{:.4},{:.3e},\
             0x{:016x},0x{:016x}",
            m.n_particles,
            m.steps,
            m.e0,
            m.ef,
            m.rel_energy_drift,
            m.virial_ratio,
            m.momentum_drift,
            m.energy_bits,
            m.pos0_bits
        );
    }
    let cons_path = out_dir.join("conservation_summary.csv");
    fs::write(&cons_path, cons)
        .map_err(|e| format!("write '{}': {e}", cons_path.display()))?;

    let mut rc = String::from("r_mid,v_circ_mean,particle_count\n");
    for bin in &curve {
        let _ = writeln!(rc, "{:.3},{:.5},{}", bin.r_mid, bin.v_circ_mean, bin.count);
    }
    let rc_path = out_dir.join("rotation_curve.csv");
    fs::write(&rc_path, rc).map_err(|e| format!("write '{}': {e}", rc_path.display()))?;
    Ok(())
}

fn main() -> Result<(), String> {
    let args: Vec<String> = env::args().skip(1).collect();
    let cfg_path = galaxy_nbody_model::default_config_path();
    let cfg = galaxy_nbody_model::load_config(&cfg_path)?;
    if let (Some(flag), Some(out_dir)) = (args.first(), args.get(1))
        && flag == "--emit-csvs"
    {
        write_visual_csvs(Path::new(out_dir), &cfg)?;
        println!("Wrote galaxy conservation and rotation-curve CSVs to {out_dir}");
        return Ok(());
    }
    let s = galaxy_nbody_model::run_galaxy_verification(&cfg)?;
    println!(
        "Verified {} (parity dE/E={:+.3e} energy_bits=0x{:016x} | \
         spiral virial={:.3} v_peak={:.3} | merger virial={:.3} | preview={} px)",
        s.study_id,
        s.parity.rel_energy_drift,
        s.parity.energy_bits,
        s.spiral.virial_ratio,
        s.peak_v_circ,
        s.merger.virial_ratio,
        s.preview_pixels
    );
    Ok(())
}
