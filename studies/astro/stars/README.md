# Stars, Compact Objects, TDE & Transients Study (`Track E`)

Runnable workspace crate `stars-model` under `studies/astro/stars/` validating
the five Track E quantitative external oracles from `atome-astro::oracles::stars`:

| Oracle | External Reference | Acceptance Gate |
| :--- | :--- | :--- |
| 7. Piecewise-polytropic TOV (`SLy4`, `AP4`, `MPA1`, `H4`) | Read et al. (2009) Table II/III | `M_max < 1.5%`, `R_1.4 < 2.0%` |
| 8. Self-lensed pulsar waveform (GL-32 + Binet RK4) | Bogdanov et al. (2019) / Beloborodov (2002) | `wf_max < 0.5%`, `binet < 1e-4 rad`, `vis > 0.55` |
| 9. Solar limb darkening (`373.7–850 nm`, 1D LTE RT) | Neckel & Labs (1994) Table 1 (`T_eff = 5772 K`) | `max_rms < 0.025` (zero fitted parameters) |
| 10. Type Ia `W7` bolometric curve & `Si II 6355 Å` | Nomoto et al. (1984) + Arnett (1982) + CRAM-16 | `t_peak in [17, 20.5] d`, `L_peak in [1.15e43, 1.65e43]`, `arnett in [0.90, 1.12]` |
| 11. CRAM-16 `56Ni -> 56Co -> 56Fe` & r-process | Exact Bateman analytical solution | `rel_inf < 1e-13`, active `max_rel < 1e-13`, mass-cons `< 1e-14` |

## Commands

```bash
cargo test -p stars-model --locked
cargo run -p stars-model --locked
cargo run -p stars-model --locked -- --emit-oracles studies/astro/stars/results/track_e_verify
typst compile --root . studies/astro/stars/report/atome-study-stars.typ export/atome-study-stars.pdf
```
