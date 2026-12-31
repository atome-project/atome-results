// SPDX-License-Identifier: MIT

//! Structured `tracing` logging setup for `atome-cli`, delegating to `atome-study-cli`.
//!
//! Supports `--log-level <trace|debug|info|warn|error|off>`, `--log-format <text|json>`,
//! `--log-no-time`, `ATOME_LOG` (`level=...,format=...` or bare tokens), and `RUST_LOG`.
//! Output always targets `stderr` so structured `stdout` tables/reports remain clean.

pub use atome_study_cli::{LogConfig, LogFormat, init_logging};

use crate::error::{CliError, CliResult};

// - functions section                                                                - //

/// Extracts global logging flags from `args`, layering them over `ATOME_LOG` / `RUST_LOG`.
///
/// # Errors
///
/// Returns [`CliError::Usage`] on missing or invalid logging flag values.
pub fn parse_global_log_args(args: &[String]) -> CliResult<(LogConfig, Vec<String>)> {
    atome_study_cli::parse_global_log_args(args)
        .map_err(|e| CliError::Usage(e.to_string()))
}

/// Pure env-injected variant of [`parse_global_log_args`] for deterministic tests.
///
/// # Errors
///
/// Returns [`CliError::Usage`] on missing or invalid logging flag values.
#[cfg(test)]
pub fn parse_global_log_args_with_env(
    args: &[String],
    atome_log: Option<&str>,
    rust_log: Option<&str>,
) -> CliResult<(LogConfig, Vec<String>)> {
    atome_study_cli::parse_global_log_args_with_env(args, atome_log, rust_log)
        .map_err(|e| CliError::Usage(e.to_string()))
}
