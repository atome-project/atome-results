# Track E Verification Results (`track_e_verify/`)

Generated deterministically by:

```bash
cargo run -p stars-model --locked -- --emit-oracles studies/astro/stars/results/track_e_verify
```

All files are checksummed in `track_e_verify/SHA256SUMS`:

- `oracle_tov_eos.csv` — Read et al. (2009) Table II/III 4-EOS `M(R)` residuals
- `oracle_nicer_pulse.csv` — 64-bin self-lensed pulsar flux and RVM EVPA profile
- `oracle_neckel_labs.csv` — 5-wavelength 1D LTE RT solar limb-darkening RMS residuals
- `oracle_snia_w7.csv` — 40-epoch CRAM-16 + Arnett (1982) Type Ia `W7` light curve
- `oracle_cram16_bateman.csv` — 7-epoch `56Ni -> 56Co -> 56Fe` vs. exact Bateman errors
- `manifest.txt` — scalar summary metrics across all 5 Track E oracles
