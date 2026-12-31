// SPDX-License-Identifier: MIT

//! Shared typed error handling and structured `tracing` CLI setup for
//! `atome-results` study binaries.
//!
//! Enforces unified CLI logging flags (`--log-level`, `--log-format`, `--quiet`,
//! `--log-no-time`), environment fallbacks (`ATOME_LOG`, `RUST_LOG`), strict
//! `stderr` log routing, and deterministic process exit codes (`0`, `1`, `2`, `3`).
#![forbid(unsafe_code)]
#![warn(missing_docs)]

use std::fs;
use std::path::Path;
use std::process::ExitCode;

use serde::de::DeserializeOwned;
use thiserror::Error;
use tracing_subscriber::EnvFilter;

// - types section                                                                    - //

/// Convenience result alias for `atome-results` study binaries.
pub type StudyResult<T> = Result<T, StudyError>;

// - enumerations section                                                             - //

/// Unified error type for `atome-results` study runners and binaries.
#[derive(Debug, Error)]
pub enum StudyError {
    /// Invalid CLI flag, argument count, or usage error (exit code `2`).
    #[error("usage error: {0}")]
    Usage(String),
    /// Contextual filesystem or OS I/O failure (exit code `1`).
    #[error("{context}: {source}")]
    Io {
        /// Human-readable operation context (e.g., `"write oracle CSV"`).
        context: String,
        /// Underlying OS I/O error.
        #[source]
        source: std::io::Error,
    },
    /// Bare filesystem or OS I/O failure (exit code `1`).
    #[error("I/O error: {0}")]
    StdIo(#[from] std::io::Error),
    /// Physics, convergence, parity, or oracle gate failure (exit code `3`).
    #[error("gate failed: {0}")]
    GateFailed(String),
    /// Domain or runtime failure (exit code `1`).
    #[error("{0}")]
    Runtime(String),
}

/// Output encoding for structured `tracing` events written to `stderr`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum LogFormat {
    /// Human-readable single-line console format (default).
    Text,
    /// Machine-readable JSON lines format.
    Json,
}

// - structures section                                                               - //

/// Resolved logging configuration parsed from CLI flags and environment variables.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct LogConfig {
    /// Filter directive passed to `tracing_subscriber::EnvFilter`.
    pub filter: String,
    /// Wire format for `stderr` log events.
    pub format: LogFormat,
    /// Whether wall-clock timestamps are included in emitted events.
    pub show_time: bool,
}

impl Default for LogConfig {
    // required functions
    fn default() -> Self {
        Self {
            filter: "info".to_owned(),
            format: LogFormat::Text,
            show_time: true,
        }
    }
}

impl StudyError {
    // constructors

    /// Wraps an `std::io::Error` with explicit operation context.
    #[must_use]
    pub fn io(context: impl Into<String>, source: std::io::Error) -> Self {
        Self::Io {
            context: context.into(),
            source,
        }
    }

    // functions

    /// Maps this error to a unified CLI exit code (`2` usage, `3` gate, `1` runtime).
    ///
    /// # Examples
    ///
    /// ```
    /// use std::process::ExitCode;
    /// use atome_study_cli::StudyError;
    ///
    /// assert_eq!(StudyError::Usage("bad flag".into()).exit_code(), ExitCode::from(2));
    /// assert_eq!(StudyError::GateFailed("drift".into()).exit_code(), ExitCode::from(3));
    /// assert_eq!(StudyError::Runtime("boom".into()).exit_code(), ExitCode::FAILURE);
    /// ```
    #[must_use = "return this ExitCode from main"]
    pub fn exit_code(&self) -> ExitCode {
        match self {
            Self::Usage(_) => ExitCode::from(2),
            Self::GateFailed(_) => ExitCode::from(3),
            Self::Io { .. } | Self::StdIo(_) | Self::Runtime(_) => ExitCode::FAILURE,
        }
    }
}

// - functions section                                                                - //

fn parse_level_token(raw: &str) -> Option<&'static str> {
    match raw.trim().to_ascii_lowercase().as_str() {
        "trace" => Some("trace"),
        "debug" => Some("debug"),
        "info" => Some("info"),
        "warn" | "warning" => Some("warn"),
        "error" => Some("error"),
        "off" | "none" | "quiet" => Some("off"),
        _ => None,
    }
}

fn parse_format_token(raw: &str) -> Option<LogFormat> {
    match raw.trim().to_ascii_lowercase().as_str() {
        "text" => Some(LogFormat::Text),
        "json" => Some(LogFormat::Json),
        _ => None,
    }
}

fn apply_atome_log_env(spec: &str, cfg: &mut LogConfig) {
    for raw_tok in spec.split(',') {
        let tok = raw_tok.trim();
        if tok.is_empty() {
            continue;
        }
        if let Some((k, v)) = tok.split_once('=') {
            match k.trim().to_ascii_lowercase().as_str() {
                "level" => {
                    if let Some(lvl) = parse_level_token(v) {
                        lvl.clone_into(&mut cfg.filter);
                    } else if !v.trim().is_empty() {
                        v.trim().clone_into(&mut cfg.filter);
                    }
                }
                "format" => {
                    if let Some(fmt) = parse_format_token(v) {
                        cfg.format = fmt;
                    }
                }
                "time" | "timestamps" => match v.trim().to_ascii_lowercase().as_str() {
                    "0" | "false" | "no" | "off" => cfg.show_time = false,
                    "1" | "true" | "yes" | "on" => cfg.show_time = true,
                    _ => {}
                },
                _ => {}
            }
        } else if let Some(lvl) = parse_level_token(tok) {
            lvl.clone_into(&mut cfg.filter);
        } else if let Some(fmt) = parse_format_token(tok) {
            cfg.format = fmt;
        }
    }
}

/// Extracts global `--log-level`, `--log-format`, `--quiet`/`-q`, and `--log-no-time`
/// flags from `args`, layering them over `ATOME_LOG` and `RUST_LOG` defaults.
///
/// # Errors
///
/// Returns [`StudyError::Usage`] when a logging flag is missing its value or carries an
/// unrecognized level/format token.
pub fn parse_global_log_args(args: &[String]) -> StudyResult<(LogConfig, Vec<String>)> {
    let atome_env = std::env::var("ATOME_LOG").ok();
    let rust_log_env = std::env::var("RUST_LOG").ok();
    parse_global_log_args_with_env(args, atome_env.as_deref(), rust_log_env.as_deref())
}

/// Pure env-injected variant of [`parse_global_log_args`] for deterministic tests.
///
/// # Examples
///
/// ```
/// use atome_study_cli::{LogFormat, parse_global_log_args_with_env};
///
/// let args = vec!["--log-format=json".into(), "--quiet".into(), "--out".into()];
/// let (cfg, rest) =
///     parse_global_log_args_with_env(&args, Some("level=debug"), Some("trace"))?;
/// assert_eq!(cfg.filter, "error");
/// assert_eq!(cfg.format, LogFormat::Json);
/// assert_eq!(rest, vec!["--out"]);
/// # Ok::<(), atome_study_cli::StudyError>(())
/// ```
///
/// # Errors
///
/// Returns [`StudyError::Usage`] on missing or invalid logging flag values.
pub fn parse_global_log_args_with_env(
    args: &[String],
    atome_log: Option<&str>,
    rust_log: Option<&str>,
) -> StudyResult<(LogConfig, Vec<String>)> {
    let mut cfg = LogConfig::default();
    if let Some(spec) = atome_log {
        apply_atome_log_env(spec, &mut cfg);
    } else if let Some(spec) = rust_log.filter(|s| !s.trim().is_empty()) {
        spec.trim().clone_into(&mut cfg.filter);
    }

    let mut rest = Vec::with_capacity(args.len());
    let mut i = 0_usize;
    while let Some(arg) = args.get(i) {
        if arg == "--" {
            rest.extend(args[i..].iter().cloned());
            break;
        }
        if arg == "--log-level" {
            let val = args.get(i + 1).ok_or_else(|| {
                StudyError::Usage("--log-level requires a value".to_owned())
            })?;
            let lvl = parse_level_token(val).ok_or_else(|| {
                StudyError::Usage(format!(
                    "invalid --log-level '{val}' \
                     (expected: trace|debug|info|warn|error|off)"
                ))
            })?;
            lvl.clone_into(&mut cfg.filter);
            i += 2;
        } else if let Some(val) = arg.strip_prefix("--log-level=") {
            let lvl = parse_level_token(val).ok_or_else(|| {
                StudyError::Usage(format!(
                    "invalid --log-level '{val}' \
                     (expected: trace|debug|info|warn|error|off)"
                ))
            })?;
            lvl.clone_into(&mut cfg.filter);
            i += 1;
        } else if arg == "--log-format" {
            let val = args.get(i + 1).ok_or_else(|| {
                StudyError::Usage("--log-format requires a value".to_owned())
            })?;
            cfg.format = parse_format_token(val).ok_or_else(|| {
                StudyError::Usage(format!(
                    "invalid --log-format '{val}' (expected: text|json)"
                ))
            })?;
            i += 2;
        } else if let Some(val) = arg.strip_prefix("--log-format=") {
            cfg.format = parse_format_token(val).ok_or_else(|| {
                StudyError::Usage(format!(
                    "invalid --log-format '{val}' (expected: text|json)"
                ))
            })?;
            i += 1;
        } else if arg == "--quiet" || arg == "-q" {
            "error".clone_into(&mut cfg.filter);
            i += 1;
        } else if arg == "--log-no-time" {
            cfg.show_time = false;
            i += 1;
        } else {
            rest.push(arg.clone());
            i += 1;
        }
    }
    Ok((cfg, rest))
}

/// Initializes the global `tracing` subscriber targeting `stderr`.
///
/// Repeated calls in the same process are ignored safely (`try_init`).
pub fn init_logging(cfg: &LogConfig) {
    let filter =
        EnvFilter::try_new(&cfg.filter).unwrap_or_else(|_| EnvFilter::new("info"));
    match (cfg.format, cfg.show_time) {
        (LogFormat::Text, true) => {
            let _ = tracing_subscriber::fmt()
                .with_env_filter(filter)
                .with_writer(std::io::stderr)
                .with_ansi(false)
                .with_target(false)
                .try_init();
        }
        (LogFormat::Text, false) => {
            let _ = tracing_subscriber::fmt()
                .with_env_filter(filter)
                .with_writer(std::io::stderr)
                .with_ansi(false)
                .with_target(false)
                .without_time()
                .try_init();
        }
        (LogFormat::Json, true) => {
            let _ = tracing_subscriber::fmt()
                .with_env_filter(filter)
                .with_writer(std::io::stderr)
                .json()
                .try_init();
        }
        (LogFormat::Json, false) => {
            let _ = tracing_subscriber::fmt()
                .with_env_filter(filter)
                .with_writer(std::io::stderr)
                .json()
                .without_time()
                .try_init();
        }
    }
}

/// Loads and deserializes a JSON configuration file from `path`.
///
/// # Examples
///
/// ```
/// use atome_study_cli::load_json_config;
///
/// let path = std::env::temp_dir()
///     .join(format!("atome_study_cli_doc_{}.json", std::process::id()));
/// std::fs::write(&path, r#"{"case":"demo","n":4}"#)?;
/// let val: serde_json::Value = load_json_config(&path)?;
/// std::fs::remove_file(&path)?;
/// assert_eq!(val["n"], 4);
/// # Ok::<(), Box<dyn std::error::Error>>(())
/// ```
///
/// # Errors
///
/// Returns [`StudyError::Io`] if reading fails or [`StudyError::Runtime`] if JSON parsing fails.
pub fn load_json_config<T: DeserializeOwned>(path: &Path) -> StudyResult<T> {
    let raw = fs::read_to_string(path)
        .map_err(|e| StudyError::io(format!("read '{}'", path.display()), e))?;
    serde_json::from_str(&raw)
        .map_err(|e| StudyError::Runtime(format!("parse '{}': {e}", path.display())))
}

/// Runs a standard study binary: parses global logging flags, initializes `tracing`,
/// prints `usage` on `-h`/`--help`, invokes `f` with the remaining args, and reports
/// the final [`ExitCode`] via [`finish_study_result`].
#[allow(clippy::print_stdout, reason = "CLI --help output belongs on stdout")]
#[must_use = "return this ExitCode from main"]
pub fn run_study_cli(
    study: &str,
    usage: &str,
    f: impl FnOnce(&[String]) -> StudyResult<()>,
) -> ExitCode {
    let raw_args: Vec<String> = std::env::args().skip(1).collect();
    let (log_cfg, args) = match parse_global_log_args(&raw_args) {
        Ok(parsed) => parsed,
        Err(err) => return finish_study_result(study, Err(err)),
    };
    init_logging(&log_cfg);
    if args.iter().any(|a| a == "-h" || a == "--help") {
        println!("{usage}");
        return ExitCode::SUCCESS;
    }
    finish_study_result(study, f(&args))
}

/// Converts a [`StudyResult`] into a process [`ExitCode`], emitting structured
/// `tracing::error!` diagnostics to `stderr` for runtime/gate failures.
#[allow(
    clippy::print_stderr,
    reason = "CLI usage errors must print before or regardless of tracing level"
)]
#[must_use = "return this ExitCode from main"]
pub fn finish_study_result(study: &str, res: StudyResult<()>) -> ExitCode {
    match res {
        Ok(()) => ExitCode::SUCCESS,
        Err(err @ StudyError::Usage(_)) => {
            eprintln!("{err}");
            err.exit_code()
        }
        Err(err) => {
            tracing::error!(study, error = %err, "study failed");
            err.exit_code()
        }
    }
}

// - tests section                                                                    - //

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn exit_codes_match_ecosystem_contract() {
        assert_eq!(
            StudyError::Usage("bad".into()).exit_code(),
            ExitCode::from(2)
        );
        assert_eq!(
            StudyError::GateFailed("drift".into()).exit_code(),
            ExitCode::from(3)
        );
        assert_eq!(
            StudyError::Runtime("boom".into()).exit_code(),
            ExitCode::FAILURE
        );
        assert_eq!(
            StudyError::io(
                "open",
                std::io::Error::new(std::io::ErrorKind::NotFound, "missing"),
            )
            .exit_code(),
            ExitCode::FAILURE
        );
    }

    #[test]
    fn log_args_support_quiet_json_and_env_precedence() {
        let args: Vec<String> = ["--log-format=json", "--quiet", "--emit-oracles", "out"]
            .into_iter()
            .map(str::to_owned)
            .collect();
        let (cfg, rest) =
            parse_global_log_args_with_env(&args, Some("level=debug"), Some("trace"))
                .unwrap_or_else(|e| panic!("unexpected error: {e}"));
        assert_eq!(cfg.filter, "error");
        assert_eq!(cfg.format, LogFormat::Json);
        assert_eq!(rest, vec!["--emit-oracles", "out"]);
    }

    #[test]
    fn rust_log_fallback_and_invalid_flag_error() {
        let (cfg, rest) = parse_global_log_args_with_env(&[], None, Some("debug"))
            .unwrap_or_else(|e| panic!("unexpected error: {e}"));
        assert_eq!(cfg.filter, "debug");
        assert_eq!(rest, Vec::<String>::new());

        let bad = vec!["--log-level".to_owned(), "loud".to_owned()];
        let err = parse_global_log_args_with_env(&bad, None, None)
            .err()
            .unwrap_or_else(|| panic!("expected usage error"));
        assert_eq!(err.exit_code(), ExitCode::from(2));
    }
}
