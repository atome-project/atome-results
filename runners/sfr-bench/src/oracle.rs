// SPDX-License-Identifier: MIT

//! Dual-oracle Monte Carlo parity dashboard (`OpenMC` vs. `atome-mc` shadow-mode contract)
//! with zero compile-time dependency on `atome-mc` (`atome-sfr-bench oracle-dashboard`).
//!
//! Operates strictly across a CSV/file boundary so `atome-results` remains decoupled from
//! Monte Carlo solver crates while enforcing the `N >= 3` consecutive-release `<= 2 sigma`
//! per-domain promotion gate.

use std::collections::BTreeMap;
use std::fmt::Write as _;
use std::fs;
use std::path::Path;
use std::process::ExitCode;

use crate::error::{CliError, Result as CliResult};

// - constants section                                                                - //

/// Required consecutive releases passing `z_score <= 2.0` before recommending promotion.
pub const DEFAULT_MIN_CONSECUTIVE_RELEASES: usize = 3;

/// Divergence threshold in units of combined `1 sigma` statistical uncertainty.
pub const TWO_SIGMA_THRESHOLD: f64 = 2.0;

// - enumerations section                                                             - //

/// Reference Monte Carlo oracle mode selected via `--oracle openmc|atome-mc|dual`.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum OracleKind {
    /// External `OpenMC` reference oracle only.
    OpenMc,
    /// Native `atome-mc` oracle only (strict CSV/file boundary, no compile-time link).
    AtomeMc,
    /// Dual shadow mode comparing `atome-mc` against `OpenMC` with `2 sigma` gating.
    #[default]
    DualShadow,
}

impl OracleKind {
    // constructors
    /// Parses `"openmc"`, `"atome-mc"`, or `"dual"` (case-insensitive, trimmed).
    ///
    /// # Examples
    ///
    /// ```
    /// use atome_sfr_bench::OracleKind;
    ///
    /// assert_eq!(OracleKind::parse("openmc").ok(), Some(OracleKind::OpenMc));
    /// assert_eq!(OracleKind::parse("atome-mc").ok(), Some(OracleKind::AtomeMc));
    /// assert_eq!(OracleKind::parse("dual").ok(), Some(OracleKind::DualShadow));
    /// assert!(OracleKind::parse("invalid").is_err());
    /// ```
    ///
    /// # Errors
    /// Returns an error string if `raw` does not match a supported oracle mode.
    pub fn parse(raw: &str) -> Result<Self, String> {
        match raw.trim().to_ascii_lowercase().as_str() {
            "openmc" => Ok(Self::OpenMc),
            "atome-mc" | "atomemc" => Ok(Self::AtomeMc),
            "dual" | "dual-shadow" => Ok(Self::DualShadow),
            other => Err(format!(
                "invalid --oracle '{other}' (expected openmc | atome-mc | dual)"
            )),
        }
    }

    // functions
    /// Canonical lowercase CLI string representation of this oracle mode.
    #[inline]
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::OpenMc => "openmc",
            Self::AtomeMc => "atome-mc",
            Self::DualShadow => "dual",
        }
    }
}

// - structures section                                                               - //

/// One paired `OpenMC` vs. `atome-mc` comparison row for a release/domain/benchmark.
#[derive(Clone, Debug, PartialEq)]
pub struct OracleComparisonRow {
    /// Release tag (evaluated in ascending lexicographic order per domain).
    pub release_id: String,
    /// Reactor domain identifier (e.g. `"sfr_spx"`, `"pwr_uo2"`, `"htgr_pb"`, `"msr_flibe"`).
    pub domain: String,
    /// Benchmark case identifier within the domain.
    pub benchmark_id: String,
    /// `OpenMC` reference effective multiplication factor.
    pub k_openmc: f64,
    /// `OpenMC` `1 sigma` statistical uncertainty `[pcm]`.
    pub sigma_openmc_pcm: f64,
    /// `atome-mc` effective multiplication factor.
    pub k_atome_mc: f64,
    /// `atome-mc` `1 sigma` statistical uncertainty `[pcm]`.
    pub sigma_atome_mc_pcm: f64,
    /// Reactivity difference `(k_atome_mc - k_openmc) * 1e5` `[pcm]`.
    pub delta_k_pcm: f64,
    /// Combined statistical uncertainty `hypot(sigma_openmc_pcm, sigma_atome_mc_pcm)` `[pcm]`.
    pub combined_sigma_pcm: f64,
    /// Normalized divergence `|delta_k_pcm| / combined_sigma_pcm`.
    pub z_score: f64,
    /// Whether `z_score <= 2.0`.
    pub within_2sigma: bool,
    /// Data provenance label (`synthetic_shadow_fixture` or `external_statepoint_csv`).
    pub provenance: String,
}

impl OracleComparisonRow {
    // constructors
    /// Constructs a validated comparison row and derives `delta_k_pcm`,
    /// `combined_sigma_pcm`, `z_score`, and `within_2sigma`.
    ///
    /// # Examples
    ///
    /// ```
    /// use atome_sfr_bench::OracleComparisonRow;
    ///
    /// let row = OracleComparisonRow::new(
    ///     "v1.0", "sfr", "bench1", 1.00000, 3.0, 1.00010, 4.0, "doctest",
    /// )
    /// .expect("valid row");
    /// assert!((row.combined_sigma_pcm - 5.0).abs() < 1.0e-12);
    /// assert!(row.within_2sigma);
    /// ```
    ///
    /// # Errors
    /// Returns [`CliError::Runtime`] if inputs are non-finite or uncertainties are non-positive.
    #[allow(
        clippy::too_many_arguments,
        reason = "explicit paired oracle observables and statistical uncertainties"
    )]
    pub fn new(
        release_id: impl Into<String>,
        domain: impl Into<String>,
        benchmark_id: impl Into<String>,
        k_openmc: f64,
        sigma_openmc_pcm: f64,
        k_atome_mc: f64,
        sigma_atome_mc_pcm: f64,
        provenance: impl Into<String>,
    ) -> CliResult<Self> {
        if !k_openmc.is_finite()
            || !k_atome_mc.is_finite()
            || !sigma_openmc_pcm.is_finite()
            || !sigma_atome_mc_pcm.is_finite()
            || sigma_openmc_pcm < 0.0
            || sigma_atome_mc_pcm < 0.0
        {
            return Err(CliError::Runtime(
                "oracle comparison row contains non-finite value or negative sigma"
                    .to_owned(),
            ));
        }
        let combined_sigma_pcm = sigma_openmc_pcm.hypot(sigma_atome_mc_pcm);
        if !combined_sigma_pcm.is_finite() || combined_sigma_pcm <= 0.0 {
            return Err(CliError::Runtime(
                "combined oracle uncertainty must be strictly positive".to_owned(),
            ));
        }
        let delta_k_pcm = (k_atome_mc - k_openmc) * 1.0e5;
        let z_score = delta_k_pcm.abs() / combined_sigma_pcm;
        Ok(Self {
            release_id: release_id.into(),
            domain: domain.into(),
            benchmark_id: benchmark_id.into(),
            k_openmc,
            sigma_openmc_pcm,
            k_atome_mc,
            sigma_atome_mc_pcm,
            delta_k_pcm,
            combined_sigma_pcm,
            z_score,
            within_2sigma: z_score <= TWO_SIGMA_THRESHOLD,
            provenance: provenance.into(),
        })
    }
}

/// Per-domain promotion recommendation produced by [`check_promotion_gate`].
#[derive(Clone, Debug, PartialEq)]
pub struct DomainPromotionStatus {
    /// Reactor domain identifier.
    pub domain: String,
    /// Trailing streak of consecutive releases where every benchmark passed `<= 2 sigma`.
    pub consecutive_releases_passing: usize,
    /// Minimum consecutive passing releases required for promotion.
    pub required_consecutive_releases: usize,
    /// Maximum `z_score` observed in the latest release for this domain.
    pub latest_max_z_score: f64,
    /// Total comparison rows evaluated for this domain.
    pub total_rows: usize,
    /// Count of comparison rows satisfying `z_score <= 2.0`.
    pub passing_rows: usize,
    /// Whether `consecutive_releases_passing >= required_consecutive_releases`.
    pub recommended_for_promotion: bool,
}

/// Aggregate dual-oracle parity dashboard returned by [`run_oracle_dashboard`].
#[derive(Clone, Debug)]
pub struct DualOracleDashboard {
    /// Active oracle mode requested on the CLI.
    pub oracle_mode: OracleKind,
    /// Minimum consecutive releases required per domain.
    pub min_consecutive_releases: usize,
    /// Detailed per-benchmark comparison rows.
    pub rows: Vec<OracleComparisonRow>,
    /// Per-domain promotion gate decisions.
    pub domain_statuses: Vec<DomainPromotionStatus>,
    /// True iff every domain present is recommended for promotion.
    pub all_domains_promotable: bool,
}

// - functions section                                                                - //

/// Parses `--oracle <openmc|atome-mc|dual>` starting at `args[*idx]`.
///
/// # Examples
///
/// ```
/// use atome_sfr_bench::{OracleKind, parse_oracle_flag};
///
/// let args = vec!["--oracle".to_owned(), "atome-mc".to_owned()];
/// let mut idx = 0;
/// let mut mode = OracleKind::OpenMc;
/// assert!(parse_oracle_flag(&args, &mut idx, &mut mode).unwrap());
/// assert_eq!(idx, 2);
/// assert_eq!(mode, OracleKind::AtomeMc);
/// ```
///
/// # Errors
/// Returns an error string if `--oracle` is missing its argument or has an invalid value.
pub fn parse_oracle_flag(
    args: &[String],
    idx: &mut usize,
    out: &mut OracleKind,
) -> Result<bool, String> {
    if args.get(*idx).map(String::as_str) != Some("--oracle") {
        return Ok(false);
    }
    let val = args
        .get(*idx + 1)
        .ok_or_else(|| "missing value after --oracle".to_owned())?;
    *out = OracleKind::parse(val)?;
    *idx += 2;
    Ok(true)
}

/// Evaluates the `N >= min_consecutive` consecutive-release `2 sigma` promotion gate
/// independently for each reactor domain present in `rows`.
///
/// Releases within each domain are ordered lexicographically by `release_id`. A release
/// passes iff all comparison rows in that `(domain, release_id)` satisfy `within_2sigma`.
///
/// # Examples
///
/// ```
/// use atome_sfr_bench::{OracleComparisonRow, check_promotion_gate};
///
/// let rows = vec![
///     OracleComparisonRow::new("v0.1", "sfr", "b1", 1.00000, 12.0, 1.00010, 12.0, "test").unwrap(),
///     OracleComparisonRow::new("v0.2", "sfr", "b1", 1.00000, 12.0, 1.00008, 12.0, "test").unwrap(),
///     OracleComparisonRow::new("v0.3", "sfr", "b1", 1.00000, 12.0, 1.00005, 12.0, "test").unwrap(),
/// ];
/// let statuses = check_promotion_gate(&rows, 3);
/// assert_eq!(statuses.len(), 1);
/// assert!(statuses[0].recommended_for_promotion);
/// ```
#[must_use]
pub fn check_promotion_gate(
    rows: &[OracleComparisonRow],
    min_consecutive: usize,
) -> Vec<DomainPromotionStatus> {
    let mut by_domain: BTreeMap<&str, BTreeMap<&str, Vec<&OracleComparisonRow>>> =
        BTreeMap::new();
    for row in rows {
        by_domain
            .entry(row.domain.as_str())
            .or_default()
            .entry(row.release_id.as_str())
            .or_default()
            .push(row);
    }

    let mut statuses = Vec::with_capacity(by_domain.len());
    for (domain, releases) in by_domain {
        let mut total_rows = 0_usize;
        let mut passing_rows = 0_usize;
        let mut release_flags: Vec<(bool, f64)> = Vec::with_capacity(releases.len());
        for rel_rows in releases.values() {
            let mut rel_pass = true;
            let mut rel_max_z = 0.0_f64;
            for r in rel_rows {
                total_rows += 1;
                if r.within_2sigma {
                    passing_rows += 1;
                } else {
                    rel_pass = false;
                }
                rel_max_z = rel_max_z.max(r.z_score);
            }
            release_flags.push((rel_pass, rel_max_z));
        }

        let mut streak = 0_usize;
        for &(passed, _) in release_flags.iter().rev() {
            if passed {
                streak += 1;
            } else {
                break;
            }
        }
        let latest_max_z_score = release_flags.last().map_or(0.0, |&(_, z)| z);
        let recommended_for_promotion = min_consecutive >= 1 && streak >= min_consecutive;
        statuses.push(DomainPromotionStatus {
            domain: domain.to_owned(),
            consecutive_releases_passing: streak,
            required_consecutive_releases: min_consecutive,
            latest_max_z_score,
            total_rows,
            passing_rows,
            recommended_for_promotion,
        });
    }
    statuses
}

/// Returns illustrative offline shadow fixtures exercising pass, short-streak, and
/// `> 2 sigma` divergence branches of the dual-oracle promotion gate.
///
/// # Examples
///
/// ```
/// use atome_sfr_bench::{
///     DEFAULT_MIN_CONSECUTIVE_RELEASES, check_promotion_gate, default_shadow_rows,
/// };
///
/// let rows = default_shadow_rows().expect("offline shadow fixtures");
/// let statuses = check_promotion_gate(&rows, DEFAULT_MIN_CONSECUTIVE_RELEASES);
/// assert_eq!(statuses.len(), 4);
/// let promoted = statuses.iter().filter(|s| s.recommended_for_promotion).count();
/// assert_eq!(promoted, 2);
/// ```
///
/// # Errors
/// Returns [`CliError`] if any fixture fails row validation.
pub fn default_shadow_rows() -> CliResult<Vec<OracleComparisonRow>> {
    let prov = "synthetic_shadow_fixture";
    let specs: &[(&str, &str, &str, f64, f64, f64, f64)] = &[
        // sfr_spx: 3 consecutive releases passing <= 2 sigma -> promotable.
        ("v0.1", "sfr_spx", "spx_aro", 1.00412, 12.0, 1.00426, 14.0),
        ("v0.2", "sfr_spx", "spx_aro", 1.00410, 11.0, 1.00420, 12.0),
        ("v0.3", "sfr_spx", "spx_aro", 1.00411, 10.0, 1.00418, 11.0),
        // pwr_uo2: 3 consecutive releases passing <= 2 sigma -> promotable.
        ("v0.1", "pwr_uo2", "tmi_pin", 1.18230, 15.0, 1.18248, 16.0),
        ("v0.2", "pwr_uo2", "tmi_pin", 1.18232, 14.0, 1.18242, 15.0),
        ("v0.3", "pwr_uo2", "tmi_pin", 1.18231, 13.0, 1.18239, 13.0),
        // htgr_pb: only 2 consecutive passing releases -> hold (2 < 3).
        (
            "v0.2",
            "htgr_pb",
            "pebble_unit",
            1.06420,
            18.0,
            1.06440,
            19.0,
        ),
        (
            "v0.3",
            "htgr_pb",
            "pebble_unit",
            1.06418,
            17.0,
            1.06432,
            18.0,
        ),
        // msr_flibe: latest release exceeds 2 sigma -> hold.
        (
            "v0.1",
            "msr_flibe",
            "msre_cell",
            1.01210,
            16.0,
            1.01224,
            16.0,
        ),
        (
            "v0.2",
            "msr_flibe",
            "msre_cell",
            1.01212,
            15.0,
            1.01268,
            15.0,
        ),
    ];
    let mut rows = Vec::with_capacity(specs.len());
    for &(rel, dom, bench, ko, so, ka, sa) in specs {
        rows.push(OracleComparisonRow::new(
            rel, dom, bench, ko, so, ka, sa, prov,
        )?);
    }
    Ok(rows)
}

fn parse_csv_rows(path: &Path) -> CliResult<Vec<OracleComparisonRow>> {
    let text = fs::read_to_string(path)?;
    let mut rows = Vec::with_capacity((text.len() / 48).max(4));
    // Reuse a single column slice buffer across lines to avoid per-row Vec allocations.
    let mut cols: Vec<&str> = Vec::with_capacity(8);
    for (line_no, raw_line) in text.lines().enumerate() {
        let line = raw_line.trim();
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        if line_no == 0 && line.starts_with("release_id") {
            continue;
        }
        cols.clear();
        cols.extend(line.split(',').map(str::trim));
        if cols.len() < 7 {
            return Err(CliError::Usage(format!(
                "{}:{}: expected >= 7 CSV columns, got {}",
                path.display(),
                line_no + 1,
                cols.len()
            )));
        }
        let parse_f64 = |idx: usize, name: &str| -> CliResult<f64> {
            cols[idx].parse::<f64>().map_err(|e| {
                CliError::Usage(format!(
                    "{}:{}: invalid {name} '{}': {e}",
                    path.display(),
                    line_no + 1,
                    cols[idx]
                ))
            })
        };
        let prov = cols.get(7).copied().unwrap_or("external_statepoint_csv");
        rows.push(OracleComparisonRow::new(
            cols[0],
            cols[1],
            cols[2],
            parse_f64(3, "k_openmc")?,
            parse_f64(4, "sigma_openmc_pcm")?,
            parse_f64(5, "k_atome_mc")?,
            parse_f64(6, "sigma_atome_mc_pcm")?,
            prov,
        )?);
    }
    if rows.is_empty() {
        return Err(CliError::Usage(format!(
            "{}: no comparison rows found",
            path.display()
        )));
    }
    Ok(rows)
}

fn write_dashboard_csv(path: &Path, dash: &DualOracleDashboard) -> CliResult<()> {
    const HEADER: &str = "release_id,domain,benchmark_id,oracle_mode,k_openmc,sigma_openmc_pcm,k_atome_mc,sigma_atome_mc_pcm,delta_k_pcm,combined_sigma_pcm,z_score,within_2sigma,domain_consec_pass,promote_recommended,provenance\n";
    let mut csv = String::with_capacity(HEADER.len() + dash.rows.len() * 160);
    csv.push_str(HEADER);
    for r in &dash.rows {
        let st = dash.domain_statuses.iter().find(|s| s.domain == r.domain);
        let consec = st.map_or(0, |s| s.consecutive_releases_passing);
        let promote = st.is_some_and(|s| s.recommended_for_promotion);
        let _ = writeln!(
            csv,
            "{},{},{},{},{:.7},{:.3},{:.7},{:.3},{:.3},{:.3},{:.4},{},{},{},{}",
            r.release_id,
            r.domain,
            r.benchmark_id,
            dash.oracle_mode.as_str(),
            r.k_openmc,
            r.sigma_openmc_pcm,
            r.k_atome_mc,
            r.sigma_atome_mc_pcm,
            r.delta_k_pcm,
            r.combined_sigma_pcm,
            r.z_score,
            r.within_2sigma,
            consec,
            promote,
            r.provenance,
        );
    }
    fs::write(path, csv)?;
    Ok(())
}

fn write_promotion_csv(path: &Path, statuses: &[DomainPromotionStatus]) -> CliResult<()> {
    const HEADER: &str = "domain,consecutive_releases_passing,required_consecutive_releases,latest_max_z_score,total_rows,passing_rows,recommended_for_promotion\n";
    let mut csv = String::with_capacity(HEADER.len() + statuses.len() * 80);
    csv.push_str(HEADER);
    for s in statuses {
        let _ = writeln!(
            csv,
            "{},{},{},{:.4},{},{},{}",
            s.domain,
            s.consecutive_releases_passing,
            s.required_consecutive_releases,
            s.latest_max_z_score,
            s.total_rows,
            s.passing_rows,
            s.recommended_for_promotion,
        );
    }
    fs::write(path, csv)?;
    Ok(())
}

/// Evaluates the dual-oracle parity dashboard and writes
/// `dual_oracle_dashboard.csv` and `dual_oracle_promotion_gate.csv` to `out_dir`.
///
/// # Errors
/// Returns [`CliError`] if `input_csv` fails to parse or output files cannot be written.
pub fn run_oracle_dashboard(
    out_dir: &Path,
    oracle_mode: OracleKind,
    input_csv: Option<&Path>,
) -> CliResult<DualOracleDashboard> {
    fs::create_dir_all(out_dir)?;
    let rows = match input_csv {
        Some(p) => parse_csv_rows(p)?,
        None => default_shadow_rows()?,
    };
    let domain_statuses = check_promotion_gate(&rows, DEFAULT_MIN_CONSECUTIVE_RELEASES);
    let all_domains_promotable = !domain_statuses.is_empty()
        && domain_statuses.iter().all(|s| s.recommended_for_promotion);
    let dash = DualOracleDashboard {
        oracle_mode,
        min_consecutive_releases: DEFAULT_MIN_CONSECUTIVE_RELEASES,
        rows,
        domain_statuses,
        all_domains_promotable,
    };
    write_dashboard_csv(&out_dir.join("dual_oracle_dashboard.csv"), &dash)?;
    write_promotion_csv(
        &out_dir.join("dual_oracle_promotion_gate.csv"),
        &dash.domain_statuses,
    )?;
    Ok(dash)
}

/// Dispatches `atome-cli oracle-dashboard <out_dir> [--oracle openmc|atome-mc|dual] [--input <csv>]`.
pub(crate) fn dispatch_oracle_dashboard(args: &[String]) -> ExitCode {
    let Some(dir) = args.get(2) else {
        eprintln!(
            "usage: atome-cli oracle-dashboard <out_dir> [--oracle openmc|atome-mc|dual] [--input <csv>]"
        );
        return ExitCode::from(2);
    };
    let mut oracle_mode = OracleKind::DualShadow;
    let mut input_csv: Option<std::path::PathBuf> = None;
    let mut i = 3_usize;
    while i < args.len() {
        match parse_oracle_flag(args, &mut i, &mut oracle_mode) {
            Ok(true) => continue,
            Ok(false) => {}
            Err(msg) => {
                eprintln!("usage error: {msg}");
                return ExitCode::from(2);
            }
        }
        if args[i] == "--input" {
            let Some(p) = args.get(i + 1) else {
                eprintln!("usage error: missing path after --input");
                return ExitCode::from(2);
            };
            input_csv = Some(std::path::PathBuf::from(p));
            i += 2;
        } else {
            eprintln!("usage error: unknown flag '{}'", args[i]);
            return ExitCode::from(2);
        }
    }

    match run_oracle_dashboard(Path::new(dir), oracle_mode, input_csv.as_deref()) {
        Ok(dash) => {
            let promoted = dash
                .domain_statuses
                .iter()
                .filter(|s| s.recommended_for_promotion)
                .count();
            println!(
                "oracle-dashboard ok: mode={} rows={} domains={} promoted={}/{} all_promotable={} -> {dir}",
                dash.oracle_mode.as_str(),
                dash.rows.len(),
                dash.domain_statuses.len(),
                promoted,
                dash.domain_statuses.len(),
                dash.all_domains_promotable,
            );
            ExitCode::SUCCESS
        }
        Err(err @ CliError::Usage(_)) => {
            eprintln!("{err}");
            err.exit_code()
        }
        Err(err) => {
            tracing::error!(cmd = "oracle-dashboard", error = %err, "command failed");
            err.exit_code()
        }
    }
}

// ------------------------------------------------------------------------------------ //
// - tests section                                                                    - //
// ------------------------------------------------------------------------------------ //
#[cfg(test)]
#[allow(
    clippy::unwrap_used,
    clippy::expect_used,
    clippy::panic,
    reason = "unit tests fail loudly via unwrap/expect/assert"
)]
mod tests {
    use std::time::UNIX_EPOCH;

    use super::*;

    fn temp_dir(tag: &str) -> std::path::PathBuf {
        let nanos = std::time::SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .map_or(0, |d| d.as_nanos());
        std::env::temp_dir().join(format!(
            "atome_m30_{tag}_{}_{}",
            std::process::id(),
            nanos
        ))
    }

    #[test]
    fn oracle_kind_roundtrips_and_parses_flag() {
        assert_eq!(OracleKind::parse("openmc").unwrap(), OracleKind::OpenMc);
        assert_eq!(OracleKind::parse("atome-mc").unwrap(), OracleKind::AtomeMc);
        assert_eq!(OracleKind::parse("dual").unwrap(), OracleKind::DualShadow);
        assert_eq!(OracleKind::parse(" DUAL ").unwrap(), OracleKind::DualShadow);
        assert!(OracleKind::parse("serpent").is_err());

        let args = vec!["--oracle".to_owned(), "atome-mc".to_owned()];
        let mut idx = 0_usize;
        let mut mode = OracleKind::OpenMc;
        assert!(parse_oracle_flag(&args, &mut idx, &mut mode).unwrap());
        assert_eq!(idx, 2);
        assert_eq!(mode, OracleKind::AtomeMc);
    }

    #[test]
    fn combined_sigma_and_z_score_exact() {
        let row = OracleComparisonRow::new(
            "v1.0", "sfr", "bench1", 1.00000, 3.0, 1.00010, 4.0, "unit",
        )
        .unwrap();
        assert!((row.combined_sigma_pcm - 5.0).abs() < 1.0e-12);
        assert!((row.delta_k_pcm - 10.0).abs() < 1.0e-9);
        assert!((row.z_score - 2.0).abs() < 1.0e-9);
        assert!(row.within_2sigma);

        let fail = OracleComparisonRow::new(
            "v1.0", "sfr", "bench2", 1.00000, 3.0, 1.00011, 4.0, "unit",
        )
        .unwrap();
        assert!(!fail.within_2sigma);
        assert!(fail.z_score > 2.0);
    }

    #[test]
    fn promotion_gate_enforces_consecutive_streak() {
        let rows = vec![
            OracleComparisonRow::new("v1", "d", "b", 1.0, 10.0, 1.0001, 10.0, "t")
                .unwrap(),
            OracleComparisonRow::new("v2", "d", "b", 1.0, 10.0, 1.0005, 10.0, "t")
                .unwrap(), // fail
            OracleComparisonRow::new("v3", "d", "b", 1.0, 10.0, 1.0001, 10.0, "t")
                .unwrap(),
            OracleComparisonRow::new("v4", "d", "b", 1.0, 10.0, 1.00005, 10.0, "t")
                .unwrap(),
        ];
        let st = check_promotion_gate(&rows, 3);
        assert_eq!(st[0].consecutive_releases_passing, 2);
        assert!(!st[0].recommended_for_promotion);

        let st2 = check_promotion_gate(&rows, 2);
        assert!(st2[0].recommended_for_promotion);
    }

    #[test]
    fn oracle_dashboard_emits_csv_and_parses_custom_input() {
        let dir = temp_dir("dash");
        let dash = run_oracle_dashboard(&dir, OracleKind::DualShadow, None)
            .expect("default oracle dashboard");
        assert_eq!(dash.domain_statuses.len(), 4);
        assert!(!dash.all_domains_promotable);
        let csv = fs::read_to_string(dir.join("dual_oracle_dashboard.csv")).unwrap();
        assert!(csv.contains("synthetic_shadow_fixture"));
        assert_eq!(csv.lines().count(), dash.rows.len() + 1);

        let in_csv = dir.join("custom.csv");
        fs::write(
            &in_csv,
            "release_id,domain,benchmark_id,k_openmc,sigma_openmc_pcm,k_atome_mc,sigma_atome_mc_pcm\n\
r1,sfr,c1,1.00000,10.0,1.00005,10.0\n\
r2,sfr,c1,1.00000,10.0,1.00004,10.0\n\
r3,sfr,c1,1.00000,10.0,1.00003,10.0\n",
        )
        .unwrap();
        let dash2 = run_oracle_dashboard(&dir, OracleKind::AtomeMc, Some(&in_csv))
            .expect("custom csv dashboard");
        assert!(dash2.all_domains_promotable);
        assert_eq!(dash2.oracle_mode, OracleKind::AtomeMc);

        let _ = fs::remove_dir_all(&dir);
    }
}
