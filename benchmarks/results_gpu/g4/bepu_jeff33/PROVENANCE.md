# Provenance Note — `bepu_jeff33/`

The authoritative nuclear-data bundle provenance for this directory is recorded in [`manifest.json`](manifest.json):

- **`schema_version`:** `2.0.0`
- **`library_id`:** `JEFF-3.3-ECCO1968-SPX-V15+LOCAL33-PCHIP+CM-superphenix_919+COV` (`v23 + PCHIP`)
- **`bundle_sha256`:** `ae46fbfeac1bdb7d680a7a5efeaa11ce8022bd32a5488725c21299cfeca54c9e`
- **`sha256_provenance`:** `b5869bcebda449ce2cfb0e28249cbf9cb3c3ea14e44d0c1903461b68fa7c1272`
- **Regions:** `24` state-branched regions (`10` base regions + `@void`, `@600k`, `@1500k`, `@2500k` branches)
- **Toolchain:** `NJOY2016.80`, `OpenMC-0.15+`, `HDF5 1.10.10`
- **Covariance nuclides:** `20` of `22` nuclides (`MF=31/33/35` `ERRORR` tapes)

## Removal of Stale `build_config.json`

A stale `build_config.json` from an earlier 10-region `JEFF-3.3-ECCO33-SPX-V20-COV` run (`sph_openmc: null`) was previously copied into this directory by `scripts/colab.sh` alongside the newer 24-region `v23 + PCHIP` `manifest.json` and `steady/` outputs (`410.440 s`, `k_std_pcm = 825.7888`). That contradictory `build_config.json` was removed on `2026-12-28` so `manifest.json` is the single unambiguous provenance record.
