# Review evidence (analysis only)

Built by `analysis/build_review_evidence.m` from recorded runs.

- Plateau without the size band: see `plateau_sensitivity.csv` (band_duration_h = with the 1-2 mm band).
- Avascular plateau length at 0.1 / 0.2 / 0.4 um/h: 84-216 / 192-312 / 276-384 h (runs 35-37, 40-42).
- Birth-death balance (run 35, every snapshot): `balance.csv`.
- Restart advance over t_ref {240, 288, 336} h x factor {1.25, 1.5, 2}, 3 seeds: min 96 h, median 372 h, max 576 h; positive in 27 of 27.
- Oxygen depth below the edge at 384-528 h (runs 35-37, 40-42, 24 snapshots): below c_nec 268-360 um (median 293; 3 of 24 snapshots have no ring below c_nec once averaged, as oxygen recovers in the emptied core); below c_hyp 60-80 um. Grimes2014 diffusion limit: 232 +- 22 um.
