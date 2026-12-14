# EXPERIMENT_LOG.md — human research logbook

One entry per experiment, newest first. Machine provenance (commit, dirty flag, param hash, seed, metrics) lives in `results/run_log.csv` and in each `results/runs/<run_id>/run_manifest.json`. This file records the *why* and the *takeaway*.

## Template

```markdown
### YYYY-MM-DD — <short title>
- **run_id / git_commit:** <run_id> / <short hash> (dirty: yes/no)
- **Hypothesis:** <what you expect and why, with the mechanism>
- **Change vs. previous run:** <params changed (old → new) and/or code changed (file, reason)>
- **Evidence:** <the numbers that test the hypothesis: metrics, profiles, figure paths>
- **Author:** Claude (draft), YYYY-MM-DD   ← researcher edits to record approval, e.g. "approved by <name> <date>"
- **Takeaway:** <supported / refuted / unclear, and the next step>
```

## Entries

### 2026-12-14 — Lysis sink pile-up: why the k_apo = 0 runs ran out of memory (fix checked by runs 226–227)
- **run_id / git_commit:** 20261214T190446Z_37135180 (run 226, crashed) / 50f0f11 and 20261214T165942Z_308b69b6
  (run 227) / d78b644, both dirty: no; simulation code identical (sweep `sink_fix_8mm`,
  `experiments/run_sink_fix_check.m`). Diagnosis
  from the run 60 checkpoint at 768 h (`results/checkpoints/37135180…_bd93367cb543.mat`, code 3d2b5ff); scratch
  scripts, not recorded runs.
- **Hypothesis:** the vascular A1 runs (k_apo = 0, runs 60–62) are killed by the out-of-memory killer because dead cells
  pile up in the core, and the pile-up is driven by `apply_tissue_flow`: its lysis sink is the full disc area each
  lysing cell loses (`lost.area`), even where dead discs already overlap. A pixel covered phi times then closes phi
  times more space than lysis frees, particle density grows faster than the discs shrink, and packing grows like
  exp((phi − 1) k_lys t). Refuted if turning the flow off does not stop the packing growth from the same state.
- **Change vs. previous run:** `src/abm/apply_tissue_flow.m`: the lysis sink per pixel is q_nom / max(phi_before, 1),
  with phi_before = phi_total + q_nom, i.e. the lysed share of the covered pixel (the space really freed). No
  parameter. Unit test (`test_apply_tissue_flow`: phi_before = 3 gives a third of the flow) and science test
  (`test_lysis_no_pileup`).
- **Evidence:**
  - Run 60 had no dead cells until 672 h, 2,554 at 720 h and 56,693 at 768 h (a necrosis wave in a 199k-cell tumour).
    Peak 22 µm-bin packing (disc area / bin area) went from 5.2 to 34.4 in those 48 h; 1,653 bins above 5. Finished
    vascular runs 66–80 peak at 11.1 and relax within ~100 h.
  - Sink against dead-cell packing per 20 µm pixel at 768 h: q / (packing × lysis rate) = 1.0 (median). Pixels with
    dead packing ≥ 20 close 35 % of their area per 0.5 h step.
  - Frozen-state test from 768 h (lysis, flow and mechanics only, 6 steps): with the old flow, 99th-percentile packing
    13.2 → 15.0 and peak 34 → 39; with the flow off, 12.1 → 9.4 and peak 28 → 20.
  - One step at 768 h: the flow moves the core's cells 29.7 µm inward on average; mechanics pushes them back 23.6 µm.
  - `test_lysis_no_pileup` (overlapped dead core, flow only, 10 h): old sink packing 16.3 → 116.6; new sink 16.3 → 16.2.
  - Tests: 96 of 100 test files pass in Octave 8.4. The 4 failures are not caused by the change: two gnuplot
    plotting limits (`test_mechanism_assets`, `test_plot_scaling_collapse`, fail on the old code too) and two that
    need the pending EXPERIMENT_LOG entries for the k_reg and vascular runs (`test_run_records_integrity`,
    `test_report_pack`). MATLAB's coverage plugin is not available in Octave, so line coverage was not measured.
  - Shift checks: S1 run 226 (as run 60, seed 1) reaches 1200 h with peak bin packing below 12. S2 run 227 (as
    baseline run 52, seed 1) ends within 5 % of run 52's D_end 4.82 mm; if so, recorded results stand.
  - Run 226 (new sink): same necrosis wave (1,353 dead at 720 h, 24,229 at 768 h, ~48k after), but peak 22 µm-bin
    packing stays 4.5–5.2 at every 48 h snapshot to 960 h (run 60: 34.4 at 768 h), no memory growth (~1.3 GB in
    use). It then crashed at 974 h with `project_cells_to_grid:outside`: D = 6.49 mm, 99th-percentile cell distance
    from the centroid 3.83 mm, cells at y = 0.001 mm, so the tumour reached the edge of the 8 mm domain.
  - Run 227 (new sink) against run 52 (old sink, seed 1): D_end 5.46 vs 4.82 mm (+13 %), N_prolif 26,504 vs 22,938
    (+16 %), N_nec 28,077 vs 18,283 (+54 %).
- **Author:** Claude (draft), 2026-12-14
- **Takeaway:** hypothesis supported, shift check S2 refuted. The pile-up is gone (peak packing ~5 against 34 with
  the old sink), so the out-of-memory loop of runs 60–62 is fixed. But S1 is not met: run 226 now grows past the
  8 mm domain and crashes at 974 h, and the fix moves the baseline by +13 % in D_end, beyond the 5 % bar, so vascular
  results recorded with the old sink do not stand as they are. Next step (Jacob's decision): rerun the vascular runs
  on the new sink, and give the k_apo = 0 runs a larger domain.

### 2026-12-05 — Convergence on the final model (E4): runs 145–165, to run before E5 and E6
- **run_id / git_commit:** sweep `e4_convergence`, run in the cloud container (Octave 8.4, 3 workers), simulation code
  3d2b5ff, clean (163–165 resumed from checkpoints after container restarts and record bf90e13, whose src/, config/
  and experiments/ are identical). 145 `20261210T154918Z_bfb53f3e`, 146 `20261210T154833Z_8835565c`,
  147 `20261210T154635Z_a7ac019b`, 148 `20261210T160047Z_b2432fe0`, 149 `20261210T160226Z_8d236212`,
  150 `20261210T160326Z_0d15185a`, 151 `20261210T175616Z_93ff024c`, 152 `20261210T175950Z_b0947a2f`,
  153 `20261210T175857Z_572f208b`, 154 `20261210T182534Z_a5c1b5d5`, 155 `20261210T182731Z_46990646`,
  156 `20261210T182845Z_58e6f7b8`, 157 `20261210T192608Z_908d5af9`, 158 `20261210T192856Z_5def75c5`,
  159 `20261210T192746Z_327c9cdc`, 160 `20261210T202302Z_0c982ea1`, 161 `20261210T202423Z_70b26d0e`,
  162 `20261210T202729Z_4c531543`, 163 `20261212T092549Z_62ae8f82`, 164 `20261212T084906Z_d2e1c392`,
  165 `20261212T084623Z_dad3cc79`. Seeds 1–3, one
  factor at a time from the defaults. References: A3 (69–71) for the avascular rows and baseline 52–54 for the
  vascular row.

  | Runs | Factor | Levels (default in brackets) | Arm |
  |---|---|---|---|
  | 145–150 | dx = dy (Nx = Ny = 8 mm/dx) | 10, 40 µm (20) | avascular, k_reg = Inf |
  | 151–156 | dt_bio, with dt_pde tied | 0.25, 1.0 h (0.5) | avascular, k_reg = Inf |
  | 157–162 | n_mech_iter | 5, 20 (10) | avascular, k_reg = Inf |
  | 163–165 | dx = dy | 10 µm (20) | vascular (p_sprout = 0.02 /h), default k_reg |

- **Why:** RESEARCH_PLAN 1.4 makes convergence a gate. If the default fails it, the default is refined before any
  sweep, so E4 runs before E5 and E6. The avascular rows use k_reg = Inf, where the plateau exists (decision
  2026-12-04).
- **Hypothesis:**
  - **E4-1, plateau size converged.** At each factor, the default's seed-mean band-free plateau D lies within 2 % of
    the finest level's (dx 10 µm, dt 0.25 h, 20 iterations).
    - Basis: the O2 solver's error is second order, about (dx/ℓ)²/12 with ℓ = 0.105 mm in the rim: 0.3 % at 20 µm
      and 1.2 % at 40 µm.
    - Division, apoptosis and lysis use exact per-step hazards. The necrosis timer (T_nec = 6 h) is resolved at
      every dt.
    - Fewer mechanics iterations leave cells more overlapped, so uptake per area rises and D can fall. This is the
      factor most likely to miss.
  - **E4-2, plateau end converged.** At each factor, the default's seed-mean fingering onset (first edge mode
    > 0.1 after the core onset, E6's definition) lies within 48 h (one snapshot) of the finest level's.
    - Basis: the curvature smoothing is set in mm (`pde.curv_smooth` = 0.06 mm), not pixels, so the tension term
      does not change with dx.
    - The tension step's explicit bound at dt 1.0 h is about 1.9e-4 mm³/h, six times the default γ.
    - At dx 40 µm the smoothing spans only 1.5 pixels; noisier curvature may move that level's onset (reported,
      not tested).
  - **E4-3, switch converged (163–165).** At dx 10 µm the regime label at t_ref 408 h matches the seed-matched
    baseline on ≥ 2 of 3 seeds, and the restart time lies within 48 h of it (baseline 516–528 h).
  - **Refuted** for a factor if its test fails. The default is then refined in that factor before E5 and E6
    (RESEARCH_PLAN 1.4).
  - **Not predicted, reported:** runtime per level; core onset; births, deaths and lysis; the γ ordering check of
    RESEARCH_PLAN 1.4 waits for E6.
- **Known before launch (Claude, 2026-12-07; the hypothesis is unchanged):** E4-3 is likely to fail for a modelling
  reason, not a numerical one. `init_host_vessels` puts one parent node in every grid cell along y, and
  `initiate_sprouts` (Eq. 7 of Owen 2009) draws p_sprout per node. At dx 10 µm there are twice as many candidate
  nodes per mm of parent, so the initiation rate per mm doubles until the Delta-Notch exclusion (d_notch 0.2 mm)
  limits it. If E4-3 fails, the remedy is to define p_sprout per unit vessel length, not to refine the grid.
  **Decided (researcher, 2026-12-08, on Claude's recommendation): p_sprout is now a rate per 20 µm of parent vessel**
  (`vasc.l_node_ref`, parent nodes weighted dy/l_node_ref), before E4 runs. At the default dy the weight is exactly 1:
  a vascular simulation and the sprouting step give bitwise-identical results on the old and new code. So E4-3 now
  tests the grid, not the node count.
- **Uses of the result:** clears (or blocks) the defaults for every later sweep; the numerical error bars for
  chapter 3.
- **Change vs. previous run:** one factor per row (69–71 or 52–54 otherwise).
- **Evidence** (Claude draft, 2026-12-12; `analysis/evidence_e4.m`). The default level's values are A3's recorded
  evidence (69–71: plateau D 1.001 / 0.997 / 1.000 mm, fingering 768 / 720 / 888 h) and the baseline's (52–54), because
  their snapshots are on the OneDrive remote, not in the container. Since those runs, src/ changed only in switches
  that keep the default behaviour and in sprouting (inactive at p_sprout = 0; bitwise identical at dy 20 µm).
  - **E4-1, plateau size: supported for dx, refuted for dt_bio and n_mech_iter.** Seed-mean band-free plateau D
    (0.2 µm/h): default 0.999 mm against dx 10 µm 1.010 mm (−1.1 %), dt 0.25 h 1.028 mm (−2.8 %), 20 iterations
    1.023 mm (−2.3 %). The misses are systematic, not noise: within a level the seeds agree to 0.2–0.7 %, and D rises
    monotonically with resolution in both factors (dt 1.0 / 0.5 / 0.25 h: 0.955 / 0.999 / 1.028 mm; 5 / 10 / 20
    iterations: 0.955 / 0.999 / 1.023 mm). dx 40 µm gives 1.040 mm (+4 %), non-monotonic with dx 10 µm.
  - **E4-2, plateau end: refuted for all three factors.** Seed-mean fingering onset: default 792 h against dx 10 µm
    976 h (−184 h), dt 0.25 h 848 h (−56 h), 20 iterations 876 h (−84 h); the tolerance is 48 h. Only dx is clearly
    beyond seed noise: dx 10 µm fingers at 960–984 h on every seed, later than every A3 seed. The dt and iteration
    finest levels spread over 684–1092 h and 744–1116 h, so their misses are within the seed spread.
  - **E4-3, switch: refuted on the label, supported on the restart.** At dx 10 µm the restart is 516 h on all three
    seeds (baseline 516–528 h). The labels are ABORTED_OSCILLATORY / VASCULAR_BREAKOUT / VASCULAR_BREAKOUT against
    VASCULAR_BREAKOUT / ABORTED_OSCILLATORY / ABORTED_OSCILLATORY: 0 of 3 match. Every run sits on the classifier's
    crash-count boundary (1 or 2 crashes; 2 aborts), so the label swaps while the restart does not move.
  - Reported: no avascular run restarts (all DORMANT_PLATEAU at t_ref 408 h); core onset 252–360 h; vascular dx 10 µm
    D at 1200 h 3.87–4.26 mm. Runtime per run: dx 10 µm 19 320–19 485 s, dx 40 µm 785–807 s, dt 0.25 h 6 629–6 797 s,
    dt 1.0 h 1 662–1 685 s, 5 / 20 iterations 3 345–3 383 / 3 326–3 432 s, vascular dx 10 µm 29 231–30 679 s.
- **Author:** Claude (draft), 2026-12-05; hypothesis approved by Jacob Frusher 2026-12-07, as drafted. Evidence and
  takeaway drafted by Claude 2026-12-12, awaiting Jacob Frusher's approval.
- **Takeaway:** (Claude draft, awaiting approval) the default is converged in dx for the plateau size but not in
  dt_bio or n_mech_iter: halving dt or doubling the iterations raises D by 2–3 %, just over the 2 % bar, and the
  trend has not flattened. The plateau end moves 184 h later at dx 10 µm, beyond seed noise. The switch's restart
  time is grid-independent, but its label is not, because the runs sit on the crash-count boundary. By the
  registered rule (RESEARCH_PLAN 1.4) the default is refined before E5 and E6; which refinement, or a relaxed
  tolerance, is the researcher's decision.

### 2026-12-05 — Plateau size predicted across O2 uptake and lysis (E5): runs 90–116
- **run_id / git_commit:** filled in by the runner at launch. Sweep `e5_plateau_size`; no code change. Avascular
  (p_sprout = 0), k_reg = Inf, seeds 1–3, parents moved out of reach (`vasc.x_parent` = [1.5, 6.5] mm), on a 3 × 3
  grid: k_uptake_c ∈ {400, 800, 1600} /h × k_lys ∈ {0.015, 0.03, 0.06} /h, with τ_void = 1/k_lys. Everything else
  at `default_params`. 27 runs: the (800, 0.03) point is A3 (69–71) rerun at the new parent positions.
- **Why:** RQ1's third claim is that the plateau size follows from the O2 length and the clearance rate, calibrated
  once and then predicted (RESEARCH_PLAN 2.1). The plan's formula (2.2) leaves out apoptosis. At A3's plateau,
  apoptosis removes 5.2 of the 9.3 cells born per hour inside the rim (`analysis/measure_plateau_balance.m`, runs
  69–71). The prediction below includes it.
- **Prediction method (fixed before the runs):** `analysis/predict_plateau_size.m` at commit 1d0f5cc.
  - Model: radial O2 on a disc (linear uptake in the rim, none in the core, host bed outside); births per viable
    cell ∝ the mean cycle speed over the rim; balance (b − k_apo)·A_rim = κ·k_lys·A_core.
  - Three numbers fix it, measured on 69–71 from each band-free plateau's start to the fingering onset:
    R = 0.4973 ± 0.0012 mm; rim width w = 0.3402 ± 0.0002 mm (the core edge is where the dead fraction of cells
    crosses 0.5); b = (5.43 ± 0.05) × 10⁻³ /h per viable cell.
  - These give the O2 length in the rim, ℓ = 0.105 mm at k_c = 800 /h (scaled as √(D_c/k_c) elsewhere), the
    speed constant and κ.
- **Checks already in hand (out of sample):**
  - A1 (k_apo = 0, runs 57–59): D predicted 1.145 mm, measured 1.058 ± 0.002 (+8 %); w +3 %; β predicted 0.218,
    measured 0.185 ± 0.002 (+18 %); b +6 %. The slab formula without apoptosis gave β 0.111 (−40 %).
  - A2 (K_cyc = 0, runs 63–64, still running): predicted 1.099 mm. The runs hold at 1.06–1.10 mm before their edge
    breaks out.
  - At the reference: c_hyp depth predicted 0.071 mm, measured 0.075. Edge O2 predicted 0.453, measured 0.411; the
    measurement averages the outer 20 µm, which reads about 0.03 below the edge value.
- **Predictions** (D, w, β and b; β = R_core²/(R² − R_core²)):

  | k_c [/h] | k_lys [/h] | D [mm] | w [mm] | β | b [10⁻³ /h] |
  |---|---|---|---|---|---|
  | 400 | 0.015 | 1.770 | 0.484 | 0.258 | 5.85 |
  | 400 | 0.03 | 1.542 | 0.496 | 0.146 | 6.24 |
  | 400 | 0.06 | 1.398 | 0.508 | 0.081 | 6.59 |
  | 800 | 0.015 | 1.109 | 0.332 | 0.192 | 5.09 |
  | 800 | 0.03 | 0.995 | 0.340 | 0.111 | 5.43 |
  | 800 | 0.06 | 0.919 | 0.349 | 0.062 | 5.73 |
  | 1600 | 0.015 | 0.675 | 0.228 | 0.117 | 4.23 |
  | 1600 | 0.03 | 0.628 | 0.234 | 0.070 | 4.49 |
  | 1600 | 0.06 | 0.595 | 0.239 | 0.040 | 4.72 |

- **Hypothesis:**
  - **E5-1, size (primary).** At each of the 9 points, the seed-mean band-free plateau D (`compute_plateau_sensitivity`
    at 0.2 µm/h) lies within 10 % of the prediction.
    - The residuals must also show no trend. Regress ln(D_measured/D_predicted) of the 9 point means on ln k_c and
      ln k_lys; the fitted change across each axis (a factor of 4) must be under 5 %.
    - A point with a plateau on fewer than 2 of 3 seeds counts as a miss.
    - Refuted otherwise; the direction of the miss says which term is missing.
    - The 10 % tolerance stands after A1's +8 % (researcher, 2026-12-07): a miss at the corners is a finding about
      the balance, and the trend test says which term is missing.
  - **E5-2, rim width.** w within 10 % of the prediction at all 9 points (`measure_plateau_balance`, window from the
    plateau start to the earlier of its end and the fingering onset). Tests the O2 part on its own.
  - **E5-3, balance.** β within 25 % and b within 10 % of the prediction at all 9 points. Tests the birth–death part
    on its own. D depends on β only weakly here (about β^0.2–0.3), so E5-1 can hold while E5-3 fails.
  - **Expected biases, stated before the runs.** If the model is right, each stays inside the tolerances above.
    - Apoptotic debris fills a fraction of the rim ∝ k_apo/k_lys (7 % at the reference). At k_lys = 0.015 /h the
      rim packs fewer viable cells, so w comes out a few per cent above the prediction and β below it. At 0.06 /h
      the reverse.
    - A1 (57–59) splits its +8 % D miss into two halves. Measured in each plateau window (scratch analysis
      `densities.m`, `a1_kappa.m`, to be moved into the E5 evidence script):
      - The core holds more dead cells per necrotic death in A3 than in A1: 85 h of inflow against 76 h. A dead
        cell takes ln(1/0.09)/k_lys = 80 h to shrink to removal (`lyse_necrotic_cells`), so the extra 12 % in A3
        is apoptotic debris inside the measured core edge. Two ways this happens: debris drifts in, or the rim's debris
        (18 % of the rim's cells in A3, 1 % in A1) moves the dead-fraction edge outward.
      - Dead-cell density over viable-cell density is the same in both (2.04 against 2.03), so the core does not pack
        denser when more flows in. The earlier version of this bullet said it did; the densities refute it.
      - Using A1's own κ (+11.5 %) cuts the D miss to +5.6 % and the β miss to +7 %. The rest is births per viable
        cell, 7 % below the model.
    - So κ should fall as apoptotic debris rises relative to necrotic inflow, (k_apo/(b − k_apo)). At k_c = 400 /h
      that ratio falls (0.9 against 1.1 at the reference) and β should come out below the prediction. At 1600 /h it
      rises (1.8) and β should come out above. The births bias has no predicted direction.
  - **Not predicted, reported:** core onset, plateau length and fingering onset at every point (RQ2 data at no extra
    cost, RESEARCH_PLAN 3.3); c_hyp depth and edge O2 against the prediction.
- **Uses of the result:** if E5-1 holds, the plateau size is a prediction of the balance, not a fitted number:
  "calibrated once, then predicted across 9 points" (RESEARCH_PLAN 2.6). E5-2 and E5-3 say which half of the
  theory carries it.
- **Change vs. previous run:** k_uptake_c, k_lys and τ_void per the grid, and `vasc.x_parent` [3, 5] → [1.5, 6.5] mm
  (69–71 otherwise).
  - Why move the parents: at k_c = 400 /h the predicted edge comes within 0.12 mm of parents 1 mm from the centre,
    about one host O2 length (0.11 mm).
  - At A3's size they raise the edge O2 by about 0.002. The reference point rerun at the new positions therefore
    also tests that 69–71, which fixed the calibration, can stand for it.
- **Evidence:** pending.
- **Author:** Claude (draft), 2026-12-05; hypothesis approved by Jacob Frusher 2026-12-07, as drafted.
- **Takeaway:** pending.

### 2026-12-05 — Doubled apoptosis (E5b): runs 117–119
- **run_id / git_commit:** filled in by the runner at launch. Sweep `e5b_apoptosis`; no code change. Avascular,
  k_reg = Inf, default parents, seeds 1–3, k_apo = 2 × default = 5.78 × 10⁻³ /h. With A1 (k_apo = 0, 57–59) and A3
  (default, 69–71) this gives E5b's three levels (RESEARCH_PLAN 2.3).
- **Why:** apoptosis is the largest loss in the plateau's balance (5.2 of 9.3 births per hour at A3). A1 tests one
  side of it. Doubling k_apo tests the other side, where the model says the balance nearly closes without a core.
- **Hypothesis:**
  - **E5b-1, a plateau survives.** A band-free plateau (0.2 µm/h, ≥ 200 h) on at least 2 of 3 seeds. A smaller
    tumour has a larger proliferating share, so births per viable cell rise above the doubled k_apo (predicted
    6.18 × 10⁻³ against 5.43 × 10⁻³ /h at A3). Refuted if fewer than 2 seeds have a plateau.
  - **E5b-2, size.** The seed-mean plateau D lies within 10 % of the predicted 0.839 mm (`predict_plateau_size`, E5's
    calibration).
    - The predicted core is about 0.055 mm in radius (β = 0.018): the plateau sits just above the size at which the
      core forms.
    - A1 suggests the model overstates k_apo's effect (+8 % at k_apo = 0), so any miss should be upward. Above
      0.923 mm, the missing term is the k_apo dependence of rim debris or of core packing.
  - **Not predicted, reported:** core onset (expected later than A3's 276–312 h, since net growth is slower), plateau
    end, births, deaths and lysis.
- **Uses of the result:** completes the k_apo axis of RQ1 (0, 1×, 2×); with A1, tests the apoptosis term of the
  balance at both ends.
- **Change vs. previous run:** k_apo 2.89 × 10⁻³ → 5.78 × 10⁻³ /h (69–71 otherwise).
- **Evidence:** pending.
- **Author:** Claude (draft), 2026-12-05; hypothesis approved by Jacob Frusher 2026-12-07, as drafted.
- **Takeaway:** pending.

### 2026-12-05 — Plateau length against surface tension, with the onset prediction (E6, E7): runs 120–136
- **run_id / git_commit:** filled in by the runner at launch. Sweep `e6_gamma`; no code change. Avascular,
  k_reg = Inf, default parents. `pde.gamma_tension` ∈ {0, 1e-4, 3e-4} mm³/h × seeds 1–5, plus the default
  γ = 3e-5 at seeds 4–5 (seeds 1–3 are 69–71). 17 runs.
- **Why:** RQ2 (RESEARCH_PLAN 3). The plateau ends by fingering, and γ sets when.
  - The old sweep (6 mm domain, first model) gave plateaus of about 290 / 504 / 912 h at γ = 3e-5 / 1e-4 / 3e-4, and
    none at γ = 0 (run V).
  - A3 shows the final model's plateau ends the same way: an edge mode first exceeds 0.1 at 720–888 h.
- **Plateau end, for every run:** the fingering onset, the first sample after the core onset (N_anoxic > 50) with an
  edge mode A_l > 0.1 for some l ≥ 2. The time from core onset to fingering onset is censored at 1200 h. This is the
  quantity E7 predicts. The band-free stretch is reported beside it.
- **Hypothesis:**
  - **E6-1, γ lengthens the plateau.** Kaplan–Meier curves of the time from core onset to fingering onset differ
    across the four γ levels (log-rank p < 0.05), and the median rises with γ. Refuted otherwise.
  - **E6-2, γ does not set the size.** At each γ > 0 level, the 5-seed mean band-free plateau D lies within 3 % of the
    3e-5 level's. γ is not in the balance (`predict_plateau_size` gives 0.995 mm at every γ); the old sweep gave
    1.10 / 1.09 / 1.08 mm. Refuted if any level differs by more.
  - **E6-3, no plateau without tension.** Fewer than 2 of the 5 γ = 0 seeds have a band-free plateau ≥ 200 h.
    Refuted otherwise.
  - **E7, onset predicted from γ = 0 alone** (`docs/STABILITY_THEORY.md` §6, fixed before the runs):
    - Fit a_l and ε0_l on [t_core, t_core + 96 h] of the γ = 0 runs (`fit_mode_growth`).
    - Predict t_onset and the dominant mode l* at each γ > 0 (`predict_edge_instability`), with f_l from §3 at
      R = 0.55 mm. The plateau R is now 0.50 mm, inside §6's 10 % re-measure rule.
    - Supported if the predicted onset lies within the range of the 5 seeds at ≥ 2 of the 3 γ > 0 levels, and l*
      does not rise with γ.
  - **Not predicted, reported:** γ_crit from §4 Eq. (9); onset against γ on log axes; shed cells.
- **Uses of the result:** chapter 5 (Kaplan–Meier, predicted against measured onset); with E5's onsets, the (G, A)
  fate map (RESEARCH_PLAN 3.4).
- **Change vs. previous run:** γ per level (69–71 otherwise).
- **Evidence:** pending.
- **Author:** Claude (draft), 2026-12-05; hypothesis approved by Jacob Frusher 2026-12-07, as drafted.
- **Takeaway:** pending.

### 2026-12-05 — Pruning threshold (E9): runs 137–142
- **run_id / git_commit:** filled in by the runner at launch. Sweep `e9_wss`; no code change. Vascular
  (p_sprout = 0.02 /h), default k_reg, default parents, seeds 1–3, `vasc.wss_crit` ∈ {0.3, 0.1} Pa. Reference:
  baseline 52–54 (0.833 Pa).
- **Why:** the boom-and-bust rests on WSS pruning, and RESEARCH_PLAN 4 makes wss_crit a map axis only if it changes
  the regime.
  - New evidence (`compute_wall_shear_stress` on every snapshot of 52–54): flowing sprout segments do now exceed
    0.833 Pa. The old model's 0.34 Pa maximum no longer holds.
  - Of the flowing sprout segment-samples, 9–10 % are at ≥ 0.1 Pa, 2.4–3.2 % at ≥ 0.3 Pa and about 1 % at
    ≥ 0.833 Pa. The median is about 0 and the maximum 7.6–13.6 Pa.
  - A lower threshold therefore exempts only this high-flow tail.
- **Hypothesis:**
  - **E9-1, 0.3 Pa keeps the regime.** Exempting 2–3 % instead of about 1 % of flowing segment-samples barely slows
    pruning. The label at t_ref 408 h (`classify_switch_regime`) matches the seed-matched baseline on ≥ 2 of 3
    seeds (52–54: VASCULAR_BREAKOUT, ABORTED_OSCILLATORY, ABORTED_OSCILLATORY). Refuted otherwise.
  - **E9-2, 0.1 Pa weakens the crashes.** With about 10 % exempt, the high-flow backbone outlives more pruning
    cycles, so the seed-matched mean crash count (D13 rule) is below the baseline's (1, 2, 2). Refuted if it is
    equal or higher.
  - **Decision rule** (RESEARCH_PLAN 4.3): if the label differs from baseline on ≥ 2 of 3 seeds at either level,
    wss_crit becomes a map axis (Map C). Otherwise the boom-and-bust is robust to it, and is reported as such.
  - **Not predicted, reported:** restart time, crash depth (minimum perfused sprout segments after the restart),
    live cells at 600 and 1200 h, sprout segments at 600 h.
- **Uses of the result:** the robustness check of the boom-and-bust; decides Map C.
- **Change vs. previous run:** wss_crit 0.833 → 0.3 or 0.1 Pa (52–54 otherwise; t_ref 408 h).
- **Evidence:** pending.
- **Author:** Claude (draft), 2026-12-05; hypothesis approved by Jacob Frusher 2026-12-07, as drafted.
- **Takeaway:** pending.

### 2026-12-05 — Cell stiffness (E8a): runs 143–144 (2 runs proposed instead of the planned 6)
- **run_id / git_commit:** filled in by the runner at launch. Sweep `e8a_ecell`; no code change. Avascular,
  k_reg = Inf, default parents, seed 1, `abm.E_cell` ∈ {0.5, 2} kPa. 1 kPa is run 69.
- **Why:** E8a asks whether the stress scale enters the plateau size (RESEARCH_PLAN 2.4).
  - E_cell only scales the stress readout (`src/abm/compute_solid_stress.m`, last line); cell positions do not
    depend on it.
  - An avascular run uses the stress only in the arrest test σ < σ_arrest = 6 kPa.
  - Over 69–71 the highest live-cell stress in any snapshot is 725–802 Pa, at 48–96 h. On the plateau the 99th
    percentile is 400–500 Pa, and no cell with O2 above c_hyp is arrested. At 2 kPa the peak would be about 1.6 kPa.
- **Hypothesis:**
  - **E8a-1, no effect.** No cell reaches σ_arrest at either E_cell, so each run matches run 69 in every history
    field and every cell position. Refuted by any difference.
  - **Not predicted:** the E_cell at which arrest first appears (about 7.5 kPa, from the peak above).
- **Uses of the result:** settles E8a with 2 runs instead of 6. If refuted, stresses between snapshots run higher
  than the snapshots show, and the 6-run design (3 seeds per level) is restored.
- **Change vs. previous run:** E_cell 1 → 0.5 or 2 kPa (run 69 otherwise).
- **Evidence:** pending.
- **Author:** Claude (draft), 2026-12-05; hypothesis approved by Jacob Frusher 2026-12-07, as drafted.
- **Takeaway:** pending.

### 2026-12-08 — Map A, the switch against the gap and the sprouting rate: runs 166–225
- **run_id / git_commit:** filled in by the runner at launch. Sweep `mapA`; no code change. Vascular, default
  parameters except the parents and p_sprout, seeds 1–3, K_v = 0.01 fixed.

  | Runs | Gap g (ℓ_V = 0.228 mm) | x_parent [mm] | p_sprout [1/h] |
  |---|---|---|---|
  | 166–177 | 1ℓ_V = 0.228 mm | [2.742, 5.258] | 1.8 × 10⁻⁴, 4.5 × 10⁻⁴, 9.0 × 10⁻⁴, 1.8 × 10⁻³ |
  | 178–189 | 2ℓ_V = 0.456 mm | [2.514, 5.486] | same four |
  | 190–201 | 4ℓ_V = 0.912 mm | [2.058, 5.942] | same four |
  | 202–213 | 7ℓ_V = 1.596 mm | [1.374, 6.626] | same four |
  | 214–225 | the four gaps | as above | 0 (avascular controls) |

  The parents sit R_ref + g from the centre (x = 4 mm), with R_ref = 1.03 mm, the baseline radius at t_ref = 408 h
  (RESEARCH_PLAN 4.3).
- **Why:** RQ3 asks when angiogenesis ends the avascular phase and whether one variable collapses the switch.
  RESEARCH_PLAN 4.2 registers E, the expected sprout rate, as that variable (researcher, 2026-12-07). The p_sprout
  levels give 2, 5, 10 and 20 expected sprouts per 100 h at 2ℓ_V. They were computed on runs 47–51 and agree within 2 %
  with runs 87–89.
- **Changed from the plan, because of runs 87–89:** the plan measures the switch delay Δt_s from the start of the
  plateau. At the default k_reg there is no plateau: with the parents beyond R(t*), the tumour shrinks after the core
  forms (87–89, P2 refuted). Δt_s is therefore measured from t_ref:
  Δt_s = t_restart − 408 h, with t_restart from `classify_switch_regime`.
- **Hypothesis:**
  - **MA-1, collapse.** For each run, E is computed from the controls: Σ over parent nodes of p_sprout·v/(K_v + v),
    with v the seed-mean VEGF of that gap's control at 384–432 h, per 100 h. Over all runs that restart by 1200 h,
    Δt_s against E falls on one curve, Δt_s = t_0 + A/E, with t_0 and A fitted across all points.
    - Supported if that fit removes ≥ 80 % of the variance of Δt_s (RESEARCH_PLAN 4.4).
    - The same test is reported against the plan's first variable, Π_VEGF·e^(−g/ℓ_V), which ignores saturation. It is
      expected to remove less, because v/(K_v + v) is near 1 at 1ℓ_V.
  - **MA-2, monotone switching.** The fraction of seeds that restart by 1200 h does not fall as E rises
    (Spearman ρ ≥ 0 over the 16 points). Refuted by ρ < 0 with p < 0.05.
  - **Not predicted, reported:** regime labels, number of crashes, first perfused sprout node inside the tumour,
    whether t_0 matches the tip travel time g/u_tip, and the controls' own growth (from 87–89, expected to shrink after
    the core at 4ℓ_V and 7ℓ_V).
- **Uses of the result:** the RQ3 collapse figure and the regime map, and the gap for Map B.
- **Preconditions:** the classifier thresholds are frozen first, from the baseline and all ablations, including the
  vascular arm still to run (RESEARCH_PLAN 4.4). E4 must pass, or the default is refined first. p_sprout is now a rate per
  20 µm of parent (decision 2026-12-08); at dx = 20 µm that leaves the levels unchanged.
- **Change vs. previous run:** x_parent and p_sprout as in the table (baseline 52–56 otherwise).
- **Evidence:** pending.
- **Author:** Claude (draft), 2026-12-08; hypothesis approved by Jacob Frusher 2026-12-08, as drafted. Windows queue
  order (researcher, 2026-12-08): E4 first, then the k_reg and vascular ablation runs; Map A after both.
- **Takeaway:** pending.

### 2026-12-02 — Ablations of the five new mechanisms: runs 57–80 (revised 2026-12-03 after the baseline)
- **Why revised:** baseline H1 failed (0 of 5 avascular seeds have a dormant window), so the plateau metrics that
  A1, A2 and A3 compared against do not exist, and the reference time that A5's restart needed was then undefined.
  `docs/COOPTION_DORMANCY.md` explains the missing plateau (co-opted bed delays the necrotic core to t* = 380 h,
  when D is already 2.0 mm) and changes A3's prediction. The three open decisions were settled on 2026-12-03 as
  Claude recommended (marked *decided*).
- **run_id / git_commit:** filled in by the runner at launch. Sweeps `ablations_8mm_avascular` (57–59, 63–65,
  69–71, launched first, A3 first) and `ablations_8mm_vascular` (the other 15) through
  `experiments/run_phase_sweep.m`, after the baseline (47–56) has been recorded. Seeds 1–3, each seed-matched to
  the baseline run with the same seed and p_sprout. "Vascular" means p_sprout = 0.02 /h; "avascular" means p_sprout = 0.

  | Runs | Switched off | Setting | Arm | Reference |
  |---|---|---|---|---|
  | 57–59 | apoptosis | k_apo = 0, k_reg = Inf | avascular | 69–71 |
  | 60–62 | apoptosis | k_apo = 0 | vascular | baseline 52–54 |
  | 63–65 | O2-dependent cycle | K_cyc = 0, k_reg = Inf | avascular | 69–71 |
  | 66–68 | O2-dependent cycle | K_cyc = 0 | vascular | baseline 52–54 |
  | 69–71 | host-bed co-option | k_reg = Inf | avascular | baseline 47–49 |
  | 72–74 | host-bed co-option | k_reg = Inf | vascular | baseline 52–54 |
  | 75–77 | O2 radius weighting | `vasc.o2_map = 'perfused_unweighted'`: every perfused node supplies at weight 1 | vascular | baseline 52–54 |
  | 78–80 | VEGF uptake by all endothelium | `vasc.vegf_map = 'perfused_unweighted'`: uptake by perfused nodes only, weight 1 | vascular | baseline 52–54 |

- **Code for 75–80 (merged 2026-12-03):** two switches in `default_params.m`, `vasc.o2_map` and
  `vasc.vegf_map`, name the rule `src/vasculature/compute_vessel_source_map.m` uses for each field. The defaults
  ('perfused', 'all') are the current model: a 120 h angiogenic run on a small domain is bitwise identical to the
  code before the switches, and each switch moves that run in the expected direction. The code was merged from
  `claude/ablation-switches` (merge f0320b9) after runs 47–56 were recorded. The other 18 runs need no code
  change.
  - **'perfused_unweighted' (decided: as written):** the rule before fff13a3, except that a segment closed by solid stress
    (r_eff = 0) still supplies nothing. Before fff13a3 every parent node supplied, closed or not. Parent segments do
    close at baseline (up to 28 of 798 in runs 52–54, run 53 at 912 h), so the exact old rule would also reopen
    them. The switch as written removes only the radius weighting.
- **Test rule (all hypotheses):** for each metric, take the mean over seeds 1–3 of (ablation − seed-matched
  reference). The effect is supported if it has the predicted sign and its size exceeds twice the SD of that
  metric over the reference seeds (5 baseline seeds, or 3 seeds of 69–71); refuted if the sign is opposite or the
  size is within that spread. Window counts are compared directly, as stated in each hypothesis.
- **Hypothesis:**
  - **A3, co-option (69–71), the key test.** With no co-opted bed the core forms by diffusion limitation, as in
    runs 35–42, so a plateau returns: a dormant window (`compute_dormant_window`, baseline gate) on at least 2 of
    3 seeds, against 0 of 5 at baseline, and the first sample with N_anoxic > 50 earlier than at baseline
    (396–420 h). Refuted if fewer than 2 seeds have a window: then apoptosis or the O2-dependent cycle also
    removes the plateau, and A1/A2 say which.
  - **A1, apoptosis (57–59), on the A3 background (decided).** With no apoptotic loss the rim's net birth rate
    rises, so the plateau D is larger than in 69–71. Testable only if A3 holds; otherwise reported.
    *Why on the A3 background:* at the default k_reg there is no plateau for apoptosis to move, and Eq. 3 of
    `docs/COOPTION_DORMANCY.md` does not involve k_apo.
  - **A2, O2-dependent cycle (63–65), on the A3 background (decided).** Hypoxic but viable rim cells divide at
    the full rate, so the plateau D is larger than in 69–71. Same condition as A1.
  - **A4, co-option, vascular (72–74).** Earlier hypoxia means earlier VEGF, so the first perfused sprout node
    inside the enclosed mask (`first_perfused_sprout_inside`) appears earlier than at baseline (240–288 h on
    seeds 1–3).
  - **A5, radius weighting (75–77).** Thin perfused sprouts (r_eff/r0 about 0.4) supply O2 at full weight, so
    there are more live cells at 600 h than at baseline. This threshold-free test replaces the registered earlier
    restart (decided); the restart at the reference time is reported.
  - **A6, VEGF uptake (78–80).** Blind sprouts no longer take up VEGF, so more VEGF reaches the parents and tips.
    The first perfused sprout node inside the tumour appears earlier, and the number of sprout nodes at 600 h is
    larger, than at baseline.
  - **Not predicted, reported for every run:** crash count (D13 rule), shed cells, edge modes, births, deaths,
    lysis, runtime, domain-edge contact; restart and regime label at the reference time, 408 h (fixed
    2026-12-03, baseline addendum). Also reported: the
    vascular-arm effects of A1 and A2 (60–62, 66–68), whose direction has no basis yet.
- **Uses of the result:**
  - A3 decides whether co-option alone removed the plateau.
  - Shows which mechanisms move the plateau (on the A3 background) and the switch.
  - Mechanisms with no effect beyond seed spread are candidates to fix rather than sweep.
  - Together with the baseline, fixes the classifier thresholds before Map A (RESEARCH_PLAN 1.3, 3.3).
- **Change vs. previous run:** one mechanism off per group (table above); A1 and A2 avascular also have
  k_reg = Inf. `params.regime.t_ref_h` 288 → 408 h, which only the classifier reads, not the simulation.
  Everything else as in runs 47–56.
- **Recorded so far** (simulation code d0cd0d0, clean): 69 `20261204T104758Z_3ecf0ab0`, 70 `20261204T105052Z_9fd9c2b1`,
  71 `20261204T104152Z_a82593e8`, 57 `20261204T104506Z_da019efb`; 58 `20261205T002604Z_5eaa7f86` and 59
  `20261205T002955Z_8e5b2b4f` record b740e46, whose src/, config/ and experiments/ are identical to d0cd0d0 (both
  resumed from their checkpoints after a container restart at 23:42 on 2026-12-04).
- **Decision (researcher, 2026-12-04, on Claude's recommendation): plateaus are judged band-free.** A3's plateau sits
  at D = 1.00 mm, on the lower edge of the registered gate's 1–2 mm band. From now on a plateau is |dR/dt| < 0.2 µm/h
  for ≥ 200 h with no size band (`compute_plateau_sensitivity`, the RQ1 metric of RESEARCH_PLAN 1.1). A3 is reported
  as registered and band-free side by side; A1 and A2 compare the band-free plateau D and are descriptive, because
  their test was registered as conditional on A3 holding.
- **Evidence** (Claude draft, 2026-12-04; `analysis/evidence_ablations.m`; groups still running are pending):
  - **A3 (69–71), as registered: refuted on the window count, supported on the onset.**
    - 0 of 3 seeds pass the registered gate (needs 2). The size band, not growth, breaks the window: each seed holds
      |dR/dt| < 0.2 µm/h for 576 / 552 / 696 h (432–1008, 408–960, 384–1080 h) at a mean D of 1.001 / 0.997 /
      1.000 mm, and 20 of 49, 28 of 47 and 33 of 59 samples in those stretches lie below 1.000 mm (0.967–1.029 mm),
      which cuts the gated window to pieces of 96–144 h.
    - Band-free: a plateau of ≥ 200 h on 3 of 3 seeds (336–420 h at 0.1 µm/h, 876–900 h at 0.4 µm/h).
    - First N_anoxic > 50 at 276 / 312 / 288 h against 408 / 420 / 420 h at baseline, seed-matched: mean −124 h
      against 2 SD = 24 h of the five baseline seeds, so supported.
    - The plateau ends by the boundary instability: an edge mode first exceeds 0.1 at 768 / 720 / 888 h (l = 2, 2, 3),
      the stretch ends at 960–1080 h, and at 1200 h D = 1.09–1.13 mm with A_2 = 0.38–0.62 and the long axis at 14,
      −30 and −79° from x, not along the parents (±90°). No cell comes within 3.18 mm of the domain edge.
    - Classifier at t_ref 408 h: DORMANT_PLATEAU on all three (no restart; 2114–2265 live cells at 1200 h against
      N_ref 2393–2441).
    - Reported at 1200 h: shed 0 on every seed; born 10 926–11 028, died 8 860–9 113, lysed 8 231–8 462;
      runtime 3608–3636 s.
  - **A1 (57–59), no apoptosis: supported.** The band-free plateau D is 1.062 / 1.058 / 1.064 mm against
    1.001 / 0.997 / 1.000 mm on the matching seeds of 69–71. The mean difference is +0.062 mm, against 2 SD = 0.004 mm
    of the A3 seeds.
    - The plateaus run 432–840, 372–996 and 396–852 h (408 / 624 / 456 h).
    - Every seed also passes the registered gate (408 / 624 / 456 h): the larger plateau sits inside the 1–2 mm
      band, where A3's did not.
    - Core onset is 204 / 168 / 192 h, 84–144 h before A3's.
    - The edge fingers at 744 / 816 / 708 h (l = 3, 2, 3).
    - Seeds 1 and 3 restart at 1188 and 1164 h, so they are classed AVASCULAR_RESTART; seed 2 stays DORMANT_PLATEAU.
      With no apoptosis, the rim lobes keep growing after the fingering onset: D at 1200 h is 1.37 / 1.20 / 1.40 mm,
      with 2664–3766 live cells against 2114–2265 in A3.
    - The size is 8 % below what the balance predicts out of sample. The prediction is 1.145 mm, the measurement
      1.058 ± 0.002 mm (`analysis/measure_plateau_balance.m`, window = plateau start to fingering onset).
      - The other measures: rim width +3 %, β +18 %, births per viable cell +6 %.
      - Seed SDs are 0.2 %, 0.1 %, 1 % and 0.6 %, so the misses are systematic, not noise.
      - The balance overstates how much apoptosis shrinks the plateau. Removing apoptosis was predicted to raise D
        by 15 % and raised it by 6 %.
  - **A2 (63–65), K_cyc = 0: supported** (63 `20261205T004205Z_59d1144b`, 64 `20261205T004527Z_5ea0d797`,
    65 `20261207T225042Z_ccbfcfa7`, commit b740e46).
    - The band-free plateau D is 1.069 / 1.069 / 1.073 mm against 1.001 / 0.997 / 1.000 mm on the matching A3
      seeds. The mean difference is +0.071 mm, against 2 SD = 0.004 mm. All three also pass the registered gate
      (216 / 312 / 228 h).
    - The plateau is shorter than A3's: 336–552, 348–660 and 324–552 h. The edge fingers at 468 / 588 / 420 h,
      and all three then break out.
      - The restart comes at 816 / 900 / 852 h (AVASCULAR_RESTART).
      - D at 1200 h is 2.34 / 2.17 / 2.22 mm, with 13 361 / 9 824 / 11 292 live cells.
    - Seed 2 sheds 6 046 cells by 1200 h, against 138 and 178 on the other two and 0–45 in A1 and A3.
    - The disc balance predicted 1.099 mm out of sample, 2.6 % above the mean of 1.070 mm.
  - The vascular arm (A4–A6, 60–62, 66–68): pending.
- **Author:** Claude (draft v1 2026-12-02, v2 2026-12-03); approved by Jacob Frusher 2026-12-03, with Claude's
  recommendation on each open decision. Takeaway drafted by Claude and approved by Jacob Frusher 2026-12-08 for the
  avascular arm.
- **Takeaway:** (avascular arm, runs 57–59, 63–65, 69–71)
  - Co-option alone removed the plateau of the final model. Without the co-opted bed the core forms by diffusion
    limitation, 124 h earlier than at baseline, and the tumour holds at D = 1.00 mm for 552–696 h on every seed.
  - The registered window failed only because that plateau sits on the lower edge of the 1–2 mm band. Plateaus are
    judged band-free from now on (decision 2026-12-04).
  - Apoptosis and the O2-dependent cycle both shrink the plateau: removing either raises D by 6–7 %, far beyond the
    seed spread. Without the cycle, hypoxic rim cells divide at the full rate, so the edge fingers sooner and
    every seed breaks out by 900 h.
  - The disc balance gets the signs right but overstates both shifts: by 8 % without apoptosis, where apoptotic
    debris at the core edge is uncounted, and by 3 % without the cycle. E5 keeps its 10 % tolerance (decision
    2026-12-07).
  - The plateau ends by the boundary instability, as in the 6 mm model, not by angiogenesis.
  - The vascular arm (A4–A6, 60–62, 66–68, 72–80) is not run yet; it runs on the Windows PC after E4. Its
    takeaway, and the frozen classifier thresholds that Map A needs, follow when it is recorded.

### 2026-12-03 — Parents out of reach of the edge: runs 87–89
- **run_id / git_commit:** 87 `20261208T002137Z_e040a21f`, 88 `20261208T002512Z_4c8e67c2`, 89
  `20261208T001810Z_fe172055`; commit e8d7a56, whose src/, config/ and experiments/ are identical to d0cd0d0. Sweep
  `parents_2mm`; no code change.
  Avascular (p_sprout = 0), seeds 1–3, default parameters except the parent positions:
  `vasc.x_parent` = [2, 6] mm, 2 mm from the centre instead of 1 mm.
- **Why:** after the core forms, the baseline tumour grows only along the parents. The edge away from them stops
  although it stands on fresh bed (`docs/COOPTION_DORMANCY.md` §5). That favours conjecture A (a plateau needs the
  core to form before the edge reaches the parents) over the ring (fresh bed alone keeps an edge moving). Here the
  core forms at R ≈ 1.0 mm, 1 mm short of the parents, so A and the ring predict opposite outcomes.
- **Hypothesis:**
  - **P1, onset unchanged.** The core forms in the deep interior, where only the bed supplies O2 (Eq. 1), so
    moving the parents does not move it. The first 12 h sample with N_anoxic > 50 lies within 15 % of t* plus
    12 h (t* = 379–380 h: window 310–449 h), as the baseline onsets do (396–420 h). Refuted if any seed falls
    outside.
  - **P2, a plateau returns (A).** After the core forms the edge stops, as the baseline midline did (half-height
    0.92–1.15 mm at 960 h). On at least 2 of 3 seeds there is a plateau of at least 200 h with |dR/dt| < 0.2 µm/h
    and no size band (`compute_plateau_sensitivity` at 0.2 µm/h), starting after the onset. Refuted if fewer than
    2 seeds have one; the ring is then favoured.
  - **Not predicted, reported:** whether the plateau lies in the 1–2 mm band (the baseline midline suggests D
    near 2 mm, at the top of the band); live cells over time; whether and when the edge reaches the parents.
- **Uses of the result:** decides between A and the ring. If A holds, the parent distance decides whether the
  avascular tumour has a dormant phase at the default k_reg (it needs g > R(t*) ≈ 1.0 mm), which bears on the gap
  levels of Map A.
- **Change vs. previous run:** `vasc.x_parent` [3, 5] → [2, 6] mm, and `params.regime.t_ref_h` 288 → 408 h, which
  the simulation does not read (baseline 47–49 otherwise).
- **Evidence** (Claude draft, 2026-12-08; scratch `ev_parents.m`, same metrics as `analysis/evidence_ablations.m`):
  - **P1, supported.** First N_anoxic > 50 at 408 / 396 / 420 h, all inside 310–449 h. Seed-matched baseline: 408 /
    420 / 420 h.
  - **P2, refuted.** The longest band-free stretch at |dR/dt| < 0.2 µm/h is 96 / 24 / 48 h (948–1044, 828–852,
    1032–1080 h), all after the onset; none reaches 200 h. At 0.4 µm/h: 240 / 36 / 96 h. The registered gate
    passes on no seed.
  - **The ring is not favoured either.** The edge does not keep moving outward. The tumour shrinks after the core
    forms, then regrows:
    - D at 408 / 600 / 900 / 1200 h: 2.05 / 1.85 / 1.65 / 1.87, 2.04 / 1.83 / 1.78 / 2.12 and 2.07 / 1.83 / 1.75 /
      1.79 mm.
    - Live cells: about 12 000 at 408 h, 6 900–7 500 at 600 h and 3 500–4 300 at 900 h, then 5 200–9 100 at 1200 h.
    - Neither A (a plateau) nor the ring (an edge that keeps moving on fresh bed) predicted a shrinking tumour. But
      `docs/COOPTION_DORMANCY.md` Eq. (4) already implies it: the necrotic front follows the edge's position t*
      earlier, when the edge grew fast, so it catches up with the slow edge and the viable shell thins. Whether the
      thinning alone accounts for the loss of 8 000 live cells is untested.
  - **Reported.** Fingering at 624 / 648 / 984 h. The edge does not reach the parents: the live cell nearest a
    parent is 0.89–0.98 mm away at 480–672 h. By 1200 h it is 0.97 / 0.094 / 0.88 mm, with seed 2 regrowing
    towards one. Classifier at t_ref 408 h: DORMANT_PLATEAU on all three (no restart). Shed cells 99 / 77 / 918.
    Runtime 4956 / 5040 / 4872 s.
  - **Map A levels (RESEARCH_PLAN 4.2), recomputed as planned.** VEGF along the centre line at 384–432 h:
    v_edge = 0.114, ℓ_V = 0.217 mm (runs 47–51: 0.112, 0.217 mm). The p_sprout giving 2 / 5 / 10 / 20 expected sprouts
    per 100 h at 2ℓ_V is 1.76 × 10⁻⁴ to 1.76 × 10⁻³ /h, within 2 % of the registered levels, which therefore stand.
  - **Bearing on Map A.** With the parents beyond R(t*), the default avascular tumour has no dormant phase. At the
    large gaps (4ℓ_V and 7ℓ_V) the controls will shrink rather than hold, so the switch delay cannot be measured
    from a plateau start there. Map A's draft must define it from t_ref.
- **Author:** Claude (draft), 2026-12-03; approved by Jacob Frusher 2026-12-03. Takeaway drafted by Claude and
  approved by Jacob Frusher 2026-12-08.
- **Takeaway:**
  - The core onset is set by the host bed under the interior, not by the parents. With the parents twice as far
    away, it still falls at 396–420 h, as t* predicts (P1).
  - Keeping the edge from the parents does not bring a plateau back at the default regression rate. Conjecture A,
    as registered, is refuted; the ring is not supported either.
  - Once the core forms, the necrotic front catches up with the slow edge (`docs/COOPTION_DORMANCY.md` Eq. 4). The
    tumour loses about two thirds of its live cells and shrinks from 2.05 to about 1.7 mm, then regrows.
  - So at the default k_reg the avascular tumour has no dormant phase at either parent distance tested. A plateau
    needs the co-opted bed to be lost early (A3); the k_reg runs 81–86 test the rate.
  - For Map A: the switch delay is measured from t_ref, not from a plateau start (approved 2026-12-08). The
    controls at large gaps are expected to shrink. The sprouting levels stand, since the VEGF profile matches runs
    47–51 within 2 %.

### 2026-12-03 — Core onset against the regression rate: runs 81–86
- **run_id / git_commit:** filled in by the runner at launch. Sweep `kreg_8mm`; no code change.
  Avascular (p_sprout = 0), seeds 1–3, default parameters except k_reg:
  - 81–83: k_reg = 1/48 h;
  - 84–86: k_reg = 1/336 h.
- **Hypothesis** (`docs/COOPTION_DORMANCY.md` Eq. 3, t* = ln(1/h*)/k_reg with h* = 0.104–0.105 from the baseline):
  - **C1, onset scales with 1/k_reg.** The first 12 h sample with N_anoxic > 50 lies within 15 % of t* plus
    12 h. For φ_v = 1.22–1.23 (baseline), t* = 108–109 h for 81–83 (window 80–137 h) and 758–761 h for 84–86
    (window 633–887 h). The baseline onsets (396–420 h against t* = 379–380 h) pass the same rule. Refuted if
    any seed falls outside its window.
  - **C2, a slow regression gives no plateau.** 84–86 have no dormant window: before t* the interior is
    oxygenated and the tumour grows at about 2 µm/h, ten times the dormancy limit, through the whole band.
    Refuted if any seed has a window.
  - **Not predicted, reported:** whether 81–83 have a window. The account predicts one if and only if the
    k_reg = Inf ablation (69–71) has one, but that run has not happened.
- **Uses of the result:** tests the one quantitative prediction of the co-option account at two other rates; if
  it holds, k_reg sets when the core forms and is a natural axis for the phase map.
- **Change vs. previous run:** k_reg, and `params.regime.t_ref_h` 288 → 408 h, which the simulation does not read
  (baseline 47–49 otherwise).
- **Evidence:** pending.
- **Author:** Claude (draft), 2026-12-03; approved by Jacob Frusher 2026-12-03.
- **Takeaway:** pending.

### 2026-12-02 — Final-model baseline at 8 mm: runs 47–56
- **run_id / git_commit:** simulation code 12630f9 (clean) for all ten: 47–54 record 12630f9, 55–56 record 15cf99e,
  whose src/, config/ and experiments/ are identical. Every run restarted from 0 on that code after the launch-cap
  fix (`experiments/run_phase_sweep.m`: launches counted per boot) and resumed from its own checkpoints after
  container restarts. Launched together through `experiments/run_phase_sweep.m` (sweep `baseline_8mm`, 4 workers,
  1 BLAS thread each).
  - 47–51: avascular (p_sprout = 0), seeds 1–5: 47 `20261203T091509Z_ce967e80`, 48 `20261203T091305Z_ffada043`,
    49 `20261203T090942Z_70f75a3a`, 50 `20261203T091717Z_e479c2c0`, 51 `20261203T104847Z_7ffeb9db`.
  - 52–56: angiogenesis (p_sprout = 0.02 /h, as runs 43–45), seeds 1–5 (seed-matched to 47–51):
    52 `20261203T113705Z_b1867f4d`, 53 `20261203T113955Z_670d8d55`, 54 `20261203T115101Z_44fb62ae`,
    55 `20261203T163911Z_776d38da`, 56 `20261203T172031Z_e7d322a1`.
  - Everything else at `default_params` (t_end 1200 h, dx 20 µm, dt 0.5 h).
- **Hypothesis:**
  - **H1, plateau survives the new mechanisms (47–51).** Each avascular seed reaches a dormant window (D in 1–2 mm,
    |dR/dt| < 0.2 µm/h, ≥ 200 h; `compute_dormant_window`) with a necrotic core and proliferating rim throughout.
    Refuted if fewer than 4 of 5 seeds pass.
  - **H2, smaller plateau.** Apoptosis and the slower rim cycle lower the net birth rate in the rim, so the mean
    plateau D is below the 1.117 mm of runs 40–42. Refuted if the 5-seed mean is ≥ 1.117 mm. The size of the
    shift is not predicted: no balance formula yet includes k_apo or K_cyc. Deriving one is E5's job.
  - **H3, later plateau.** Co-opted host bed supplies O2 under the tumour for ~1/k_reg = 168 h, so hypoxia, and
    with it the plateau, starts later than the 240–324 h of runs 40–42. Refuted if the mean window start is
    ≤ 324 h. The probe on the small test domain (0 vs 449 hypoxic cells at 20 h) motivates this.
  - **H4, the switch survives (52–56).** On at least 4 of 5 seeds, a perfused sprout node lies inside the
    tumour's enclosed mask by 600 h, and growth restarts earlier than in the seed-matched control. Restart =
    first time cells exceed 1.5× the count at the reference time (D12); the reference time is the mean
    window start of 47–51, rounded to a 12 h sample.
  - **Not predicted, reported:**
    - crash count per vascular run (D13 rule);
    - regime label from `classify_switch_regime`, with params.regime.t_ref_h set to the reference time above;
    - shed cells, edge-mode amplitudes, cumulative births, deaths and lysed cells;
    - runtime per run;
    - any domain-edge contact, which is recorded as a censored end point.
- **Uses of the result:**
  - Freezes `params.regime.t_ref_h` and the classifier thresholds before Map A.
  - Sets the Map A gap levels from the measured plateau radius.
  - Decides whether single-run speed-ups are worth doing (PERFORMANCE_PLAN B).
- **Change vs. previous run:** 8 mm domain; parents at x = 3.0 / 5.0 mm; radius-weighted O2 supply; VEGF uptake
  by all endothelium; apoptosis (k_apo 2.9e-3 /h); O2-dependent cycle (K_cyc 0.25); host-bed co-option
  (k_reg 1/168 /h). All are assumed values (RESEARCH_PLAN 1.2). Runs 40–45 otherwise.
- **Evidence** (`analysis/evidence_baseline_switch.m`; mechanism in `docs/COOPTION_DORMANCY.md`, numbers from
  `analysis/evidence_cooption_dormancy.m`):
  - **H1 refuted: 0 of 5 seeds** have a dormant window. The longest qualifying stretch is a single 12 h sample
    (seed 4, 612 h, D 1.97 mm). The tumours pass through the band growing: D 1.98–2.00 mm at 384 h. After the
    necrotic core forms (first N_anoxic > 50 at 396–420 h) the edge slows to 0.5–0.6 µm/h at D 2.12–2.25 mm
    (432–528 h), above both the band and the 0.2 µm/h limit. Live cells then fall by 31–35 % (minimum at
    600–624 h, D 1.92–1.97 mm) and two lobes regrow along the parent vessels, to D 3.67–4.30 mm at 1200 h, while
    the edge away from the parents stops (`docs/COOPTION_DORMANCY.md` §5).
  - **H2, H3: not testable as registered.** Both compare a property of the dormant window, which no seed has.
    H3's reasoning holds in part: the co-opted bed delays the necrotic core to 396–420 h, close to the 379–380 h
    predicted from bed decay alone (`docs/COOPTION_DORMANCY.md` Eq. 3). But the delay removes the plateau
    instead of postponing it.
  - **H4, perfusion half: supported, 5 of 5 seeds.** First perfused sprout node inside the enclosed mask at
    240–288 h (34–436 nodes), well before 600 h.
  - **H4, restart half: not testable as registered.** The reference time, the mean window start of 47–51, does
    not exist. Descriptive, for the researcher's decision: with factor 1.5 and any reference time from 288 to
    432 h, the angiogenesis run passes 1.5× its reference count before its control on all 5 seeds (t_ref 288 h:
    control 384–396 h, angiogenesis 336–360 h; t_ref 432 h: control 792–828 h, angiogenesis 564–804 h). At 432 h
    the vascular runs hold 1.60–1.72× the live cells of their controls on every seed; at 576 and 1200 h,
    1.46–2.52× on seeds 1, 2, 3 and 5, but 1.02× and 0.96× on seed 4, which is inside a bust both times: between
    its crashes at 564 and 600 h, and 72 h after a necrosis wave that began at 1128 h while its perfused sprouts
    fell to zero (by 1176 h; `analysis/evidence_baseline_boom_bust.m`). D at 1200 h is 3.93–4.82 mm against 3.67–4.30 mm, larger on
    every seed (by 0.12–1.04 mm).
  - **Reported:**
    - crashes (D13 rule) 1 / 2 / 2 / 3 / 2 on vascular seeds 1–5;
    - what precedes them (`analysis/evidence_baseline_boom_bust.m`; figure
      `docs/report/figures/boom_bust_baseline.png`): D13's chain, on all 10. Each crash comes 60–108 h after the
      onset of a necrosis wave (> 2000 new necrotic cells per 12 h), the lag found on runs 43–45. In 14 of 15
      waves the perfused sprout segments fall below half their 120 h maximum within 48 h of onset (to
      0.000–0.499 of it); the exception begins 12 h before the end of seed 5 (0.862). The controls have neither:
      at most 1 174–1 309 new necrotic cells and a 4.8–5.9 % fall in cells per 12 h;
    - 12 of 16 perfusion collapses start a wave within 48 h. The other 4 are the earliest (276–408 h), when 0, 0,
      0 and 519 live cells stood on host bed below h* (`docs/COOPTION_DORMANCY.md` Eq. 2): the co-opted bed alone
      still fed nearly every cell, so losing the sprouts started no wave;
    - **What sets a wave's size** (Claude analysis, 2026-12-07; scratch scripts `wave_replay2.m`, `wave_replay3.m`,
      `wave_dyn.m`, seed 1 dynamic, seeds 1–5 static):
      - The first waves kill 14 700–17 800 cells above the background death rate, measured from 24 h before the
        onset to 48 h after it.
      - Live cells on bed below h* are 1 300–4 700, so they explain a third or less of the wave.
      - A static replay counts the cells pushed below c_nec once every sprout's flow is set to zero, with cells held
        fixed. On the snapshot before the collapse it gives 3 800–7 800. With the bed decayed to 48 h after the onset
        it gives 8 000–11 600.
      - A dynamic replay from the 528 h snapshot of seed 1 runs the model forward on the current code.
        - With the vessels kept, the perfusion collapses at 576 h (564 h in the run) and 22 150 cells die over
          576–648 h (21 732 in the run).
        - With every sprout removed at 528 h, about 15 300 cells die above background in 72 h, against the wave's
          15 900. Deaths then return to background.
      - So a wave is the necrosis of the cells only the sprouts were keeping alive. It plays out over about 60 h, not in
        one step. The first 12 h match the static count (7 865 deaths against 7 385 pushed below c_nec, plus about 900
        from apoptosis). The further 7 500 deaths over the next 48 h are not explained yet: the bed keeps regressing,
        the rim keeps dividing (1 100–1 800 births per 12 h), or the tissue flow keeps moving cells.
        - Bed regression is refuted (Claude, 2026-12-07). A replay from the same snapshot with the bed frozen
          (k_reg = 0 from 528 h, vessels kept) still collapses at 576 h, and 20 686 cells die over 576–648 h, against
          22 150 in the matched replay with the bed decaying (7 % fewer). The frozen bed mainly adds births (26 518
          against 18 882 over 528–672 h), so 27 976 cells are alive at 672 h against 19 100. Scratch `wave_dyn.m`,
          mode `onfrozen`; one seed, so a difference of 7 % may be within what a different random stream could give.
        - Births probably feed the second stage (Claude, 2026-12-07; one replay, confounded). With division off from
          528 h (T_cycle = Inf, mode `onnobirth`), perfusion collapses at 612 h, not 576 h, with 22 567 live cells
          against 30 823. In the first 12 h, 9 158 cells die. Over the next 24 h about 2 500 die above the background
          of about 800 per 12 h, and then deaths return to background, against about 7 500 over 48 h with division
          on. Two confounds: the later collapse, and 8 000 fewer live cells at collapse.
        - Tissue flow remains untested;
    - at 1200 h, vascular: shed cells 25 / 177 / 104 / 208 / 68; cumulative births 187–228 k, necrotic
      transitions 135–146 k, lysed 112–126 k; edge modes A_2 0.12–0.18, A_3 0.025–0.13, A_4 0.14–0.24
      (avascular breakup modes in `docs/COOPTION_DORMANCY.md` §3);
    - runtime 5426–5737 s (avascular), 8392–9088 s (vascular);
    - every run completed to 1200 h with no domain-edge contact: the closest cell came within 1.66–1.83 mm
      (avascular) and 1.08–1.34 mm (vascular) of the edge;
    - the regime label is not computed: it needs the same missing reference time.
- **Author:** Claude (draft), 2026-12-02; hypothesis approved by Jacob Frusher 2026-12-02; evidence and takeaway
  drafted by Claude 2026-12-03, approved by Jacob Frusher 2026-12-03.
- **Takeaway:** with co-option (1/k_reg = 168 h) the avascular tumour has no dormant window. The bed keeps the
  interior oxygenated until the core forms at about 400 h, when D ≈ 2.0 mm and the edge has reached the parent
  vessels; the tumour then slows, loses a third of its live cells and regrows as two lobes that lengthen along the
  parents, which run the length of the domain. Angiogenesis still enlarges the tumour: perfused sprouts are inside
  by 240–288 h on every seed and every vascular run ends larger than its control, though it grows in boom-and-bust
  cycles (1–3 crashes per run) by D13's chain: the perfused sprouts collapse, a necrosis wave follows and the
  cell count crashes 60–108 h after the wave starts. The registered restart test and the regime label need a
  reference time the baseline cannot supply (researcher to decide). Next: ablation A3 (k_reg = Inf) tests whether
  co-option alone removed the plateau, and runs 87–89 (parents 2 mm from the centre) whether growth after the
  core needs the parents.
- **Addendum (2026-12-03, Claude draft; researcher decision 2026-12-03, Jacob Frusher, on Claude's recommendation):
  the reference time.** The registered reference time, the mean window start of 47–51, does not exist. In its
  place: the mean core onset of 47–51 (first 12 h sample with N_anoxic > 50: 408 / 420 / 420 / 396 / 396 h), mean
  408.0 h, a sample time. It is the nearest event of the same kind, the time the avascular tumour stalls: after it
  the edge slows to 0.5–0.6 µm/h. It is set by bed decay (t* = 379–380 h, `docs/COOPTION_DORMANCY.md` Eq. 3), not
  by the parent position, so it should carry over to the Map A gaps (runs 87–89, P1, test this).
  `params.regime.t_ref_h` 288 → 408 h, frozen for Map A. The value was chosen after the restart sensitivity above
  was seen; it does not decide the outcome, because every reference time from 288 to 432 h gives the same answer.
  - **H4, restart half, at 408 h: supported, 5 of 5 seeds** (`analysis/evidence_baseline_switch.m`): angiogenesis
    516–528 h against control 780–804 h, 252–276 h earlier. With the perfusion half, **H4 is supported on 5 of 5
    seeds** (needs 4).
  - Regime labels (`classify_switch_regime`, other thresholds as in `default_params`): vascular seed 1
    VASCULAR_BREAKOUT, seeds 2–5 ABORTED_OSCILLATORY; every control AVASCULAR_RESTART. All ten end at 3.4–4.7× their
    N_ref, above the 2× breakout factor, so the crash count alone (1 against 2, 2, 3, 2; aborted at 2 or more)
    splits the vascular runs. The controls' label is glossed "the boundary instability", but these controls regrow
    as lobes along the parent vessels (`docs/COOPTION_DORMANCY.md` §5). Both points bear on the classifier
    thresholds, which the ablations help fix before Map A.

### 2026-12-01 — First angiogenesis runs (Phase 2 step 2.11): runs 40–45
- **run_id / git_commit:** 40 `20261201T222016Z_f413a36a` (control, seed 1), 41 `20261201T220941Z_de2acf3c` (control, seed 2), 42 `20261201T222211Z_8d272219` (control, seed 3), 43 `20261201T225008Z_d9148ae7` (angiogenesis, seed 1), 44 `20261201T223342Z_995b33ff` (angiogenesis, seed 2), 45 `20261201T223840Z_82b06617` (angiogenesis, seed 3) / 259a513 (simulation code clean). All self-recorded. Run 43 crashed at 1061 h and recorded itself (`project_cells_to_grid:outside`); its process then stalled for an hour printing `comparison_growth.pdf` in the report pack after writing every per-run record, and was stopped; the report pack was rebuilt separately.
- **Hypothesis:**
  - 40–42 (p_sprout = 0): moving the parents to x = 2.0 / 4.0 mm leaves the avascular control unchanged. Each seed has a dormant window within ±25 % of 260 h (195–325 h) at D within 2 % of 1.117 mm.
  - 43–45 (p_sprout = 0.02 /h, K_v = 1e-2, k_branch = 1/18 /h): perfused neo-vessels enter the tumour during dormancy and growth restarts earlier than in the matched-seed control. Refuted if the restart is not earlier on at least 2 of 3 seeds, or if no perfused sprout node lies inside the tumour envelope by 600 h.
- **Change vs. previous run:** parents x = 0.8 / 5.2 → 2.0 / 4.0 mm; pressure falls linearly along each parent (P_in at y = 0, P_out at y = Ly); Notch exclusion counts sprout bases; tip branching after T_branch = 18 h at assumed rate k_branch = 1/18 /h ([Anderson1998]; `docs/PHASE2_PLAN.md` pre-run checks A, B, C). Runs 35–37 otherwise.
- **Evidence** (`docs/report/decisions/` D11, D12):
  - 40–42: windows 288 / 312 / 192 h (312–600, 312–624, 324–516 h), D in window 1.117 / 1.113 / 1.117 mm. Seeds 1 and 2 **pass**; seed 3 **fails as stated**, 3 h short of 195 h (D passes). Mean 264 h vs 260 h for runs 35–37.
  - 43–45, perfusion inside the tumour: first perfused sprout node inside the enclosed mask at 288 / 528 / 336 h. **Passes on every seed.**
  - 43–45, restart: the planned measure (end of the dormant window) does not work here. Runs 43 and 45 plateau at D 1.04–1.11 mm (240–288 h), as the controls do, but growth resumes before the window detector accepts a window, so it reports 0 h. D also jumps in these runs (run 45: 1.36 → 0.94 mm in 48 h; the seal flicker of run 34). Restart from cell count instead (first time total cells exceed 1.5× the count at 288 h): 324 / 516 / 348 h vs 816 / 828 / 708 h for the matched controls, **earlier by 492 / 312 / 360 h on every seed**. Before restart all six hold 3 300–3 700 cells.
  - Not predicted: after restart the vascular tumours lose half or more of their cells within 48 h (run 45: 9 400 → 2 900; run 44: 13 500 → 4 500; run 43: 41 300 → 19 200), coinciding with perfused sprout segments falling to near zero (run 43: 0 at 768–816 h). Not yet investigated.
  - Run 43 crash state at 1061 h: 65 048 cells, y extent 0.13–6.00 mm, 144 cells within 0.1 mm of the domain edge. The tumour grew along the corridor between the parents to the y = Ly edge; the domain guard stopped it as designed.
  - The "open cavity at 12 h" printed by the evaluation is a few-pixel seeding artefact present in the controls too (≤ 0.0024 mm²).
- **Author:** Claude (draft), 2026-12-01; approved by Jacob Frusher 2026-12-02
- **Takeaway:** the control is unchanged by the parent move within seed spread (mean window 264 h, D +0 %); the 195 h floor is missed by one seed by 3 h. Researcher decision 2026-12-02: restart is measured by cell count (first time cells exceed 1.5× the 288 h count), because the window detector cannot score a plateau that ends early. Under that measure the vascular switch is supported on 3 of 3 seeds (D12): perfused sprouts reach the tumour by 288–528 h and growth restarts 312–492 h before the matched control. Next: the boom–bust after restart. Run 43 crashed at 1061 h because the tumour reached the domain edge (`project_cells_to_grid:outside`), not an engine fault: the 6 mm domain is too small for vascular growth to 1200 h.
- **Addendum (2026-12-02, Claude draft; approved by Jacob Frusher 2026-12-02): the boom–bust after restart.** Evidence D13 (`docs/report/decisions/`), deterministic replays of runs 44 and 45 (bitwise equal to their snapshots), `docs/LITERATURE_NOTES.md` 2026-12-02, `docs/PHASE2_PLAN.md` 2.11b.
  - Every crash follows a necrosis wave: 11 crashes (cells falling > 10 % per 12 h sample) on runs 43–45, each preceded by a wave (> 2000 new necrotic cells per sample). The first crash after each wave (8 of the 11) comes 60–108 h later (84 h in 5 of 8), matching lysis of the dead cohort (area to 0.09 at k_lys = 0.03 /h: 80 h); the other 3 are follow-on crashes of the same cohort at 108–156 h. Each crash removes 17–57 % of the cells.
  - Each wave follows a collapse of perfused sprouts: WSS pruning ([Owen2009], τ < 0.833 Pa for 66.7 h) removes flowing sprout bridges, because no flowing sprout segment ever reaches the threshold (max 0.34 Pa; parents 1.11 Pa). Connectivity collapses (run 45: 514 → 11 sprout segments; run 44: 748 → 31), the binary O2 source switches off, and median cell O2 falls 0.35 → 0.02. Supply off for T_nec = 6 h kills the starved cohort together.
  - Refuted causes: stress closure (reopening every closed segment, or resetting all radii to r0, restores no flow); the weaker pressure gradient of our geometry (P_in 45 mmHg: still 0 of 273 sprouts above threshold); missing radius adaptation. [Owen2009] adaptation (Eqs. 1–3, 22, Table 3) was implemented and tested: sprouts widen (median 25 µm, 2–4× the parents) but their shear falls further, to 0.04–1.4 dyn/cm², 6–200× below the pruning threshold, so adaptation cannot rescue them. The drive is Owen's Q_ref = 40 nL/min, ~200× the 0.198 nL/min fitted by [Pries2001].
  - Researcher decision 2026-12-02: adaptation stays out of the time step (no reruns); the boom–bust is reported as model behaviour with this mechanism. [Owen2009] report the same: "periods of relative stagnation followed by sudden expansions in tumour size".

### 2026-12-01 — Grid refinement with the rate-limited void sink (run 39: dx 10 µm, seed 1)
- **run_id / git_commit:** 39 `20261201T183355Z_d2d52d56` / 2a6a534 (simulation code clean), self-recorded. Rerun of run 38, which was killed at 624 h by a container restart before recording (label 38 retired).
- **Hypothesis:** with the closing in physical units (2.0a) and the A′ void sink, dx 10 µm matches dx 20 µm seed 1 (run 35): dormant window within the seed spread of runs 35–37 ± 25 %, D in window within 2 %, D at 1200 h within 10 % of run 35 (Phase 1 run W differed by 16 %). Refuted otherwise.
- **Change vs. previous run:** dx 20 → 10 µm (run 35 otherwise).
- **Evidence** (`docs/report/decisions/` D10):
  - Dormant window 204 h (seeds 240–276 h; allowed 180–345 h): **pass**. D in window 1.124 vs 1.117 mm (+0.6 %): **pass**. Onset 528 h, l = 3 (seeds 576 / 576 / 528 h).
  - D at 1200 h 2.353 vs 1.761 mm (+33.6 %; seeds 1.76–1.86 mm): **fails as stated**.
  - Why: D is computed from the hole-filled area, and at 1200 h it includes a sealed bay: A_enclosed 4.35 vs A_closed 2.88 mm². Every dx 20 µm seed seals a bay at some point (largest A_enclosed − A_closed 0.81 / 0.76 / 1.27 mm²; run 39 1.47 mm²). Run 39 also shows it at 960 h (2.74 → 2.33 mm² at 1008 h). It is the seal flicker of run 34 (channel at the closing width), not growth.
  - Cavity-free measures at 1200 h, runs 35 / 36 / 37 vs 39: cells 8242 / 8416 / 9136 vs 9406 (+9 % on the seed mean, 3 % above the largest seed); A_closed 2.43 / 2.52 / 2.73 vs 2.88 mm² (+5 % above the largest seed). Phase 1 run W: +16 %.
- **Author:** Claude (draft), 2026-12-01; approved by Jacob Frusher 2026-12-01
- **Takeaway:** refuted as stated, because the D-at-1200 h criterion measures a sealed bay, not the tumour. The dormant phase is grid-converged (D +0.6 %, window within ±25 %). Late growth at dx 10 µm sits a little above the dx 20 µm seed range (cells +9 %, footprint +5 % above the top seed), closer than in Phase 1 (+16 %). Next: late-phase size should be reported from A_closed (cell footprint) or cell count, not the hole-filled area; proposed for the Phase 3 metrics with the seal-flicker filter from run 34. Gate 1 and D5/D9 stand.

### 2026-12-01 — Rate-limited void sink (Phase 2 step 2.0b, option A′): runs 34–37
- **run_id / git_commit:** 34 `20261201T125458Z_9a9cd824` (seed 1, per-step history), 35 `20261201T124619Z_cc03351c` (seed 1), 36 `20261201T124446Z_e3793d6f` (seed 2), 37 `20261201T124422Z_bc7d7d52` (seed 3) / 3d3a8c4 (simulation code clean). All self-recorded. Run 38 (dx 10 µm) was killed by a container restart and rerun as run 39 (next entry above).
- **Hypothesis:**
  - 34: limiting the enclosed-void sink to dt/τ_void of the void area per step removes run 28's one-step cavity collapse but keeps the inward pull of necrotic volume loss. Refuted if any step removes more than 0.1 mm² of enclosed void, any 12 h window gains more than 1000 necrotic cells, or hole area exceeds 0.2 mm² before 600 h.
  - 35–37: Gate 1 survives. Each seed has a dormant window at D within 5 % of 1.10 mm and length within 25 % of 288 h.
- **Change vs. previous run:** 2.0b first attempt (holes as free boundaries, runs 29–32) reverted to the 2.0a tissue flow; the enclosed-void sink is scaled by min(1, dt_bio/τ_void), with new `params.abm.tau_void` = 1/k_lys ≈ 33 h, `[Assumed — Phase Sweep Range]` ([Bull2020] necrosis duration 48 h, also assumed there).
- **Evidence** (`docs/report/decisions/` D8, D9):
  - 35–37 Gate 1: windows 276 / 240 / 264 h (324–600, 324–564, 312–576 h), **260 ± 18 h, 95 % CI [214, 306]** (Phase 1: 288 ± 24, CI [228, 348]); D in window 1.117 mm on all seeds (+1.5 %); onset 576 / 576 / 528 h, l = 3 / 3 / 2; D at 1200 h 1.76 / 1.79 / 1.86 mm. **Passes on every seed, within all stated bounds.**
  - 34 per step: hole area at most 0.014 mm² before 600 h (run 29: 0.63 mm² at 576 h); largest gain over any 12 h window 561 necrotic cells (run 28: 2076). **These two criteria pass.**
  - 34, first criterion: the largest one-step decrease of hole area is 1.88 mm² (at 1196.5 h), so the criterion **fails as stated**. Per-step trace: from 1196 h the enclosed area alternates 2.45 ↔ 4.3 mm² between consecutive steps while the closed footprint grows smoothly (2.425 → 2.440 → 2.445 mm²). A narrow channel into a ~1.9 mm² bay sits at the 2.0a closing width, so the mask seals and unseals the bay on alternate steps. The "loss" is the bay reopening, not flow: the rate-limited sink removes at most ~1.5 % (≈ 0.03 mm²) of it per sealed step. No compaction step and no necrosis wave follow (max 12 h gain 561). This flicker occurs in 41 steps after 924 h; under the old instant sink each sealed step would have been a run-28 dump.
- **Author:** Claude (draft), 2026-12-01; approved by Jacob Frusher 2026-12-01
- **Takeaway:** supported for the physics: dormancy is restored (Gate 1 passes on all seeds, window ~10 % shorter than Phase 1, within seed spread) and the one-step collapse is gone. The run-34 hole-loss criterion was the wrong measure: it counts mask unsealing as loss. Open item: the seal of a channel at the closing width flickers step to step (2.0a residual: the seal threshold is resolved to one pixel); harmless under A′ but worth a hysteresis or a time-filter in Phase 3 metrics. Next: grid refinement (run 39, entry above), then the Phase 2 vascular steps.

### 2026-12-01 — Holes as free boundaries (Phase 2 step 2.0b): runs 29–32, refuted for dormancy
- **run_id / git_commit:** 29 `20261201T104852Z_5a9c6364` (seed 1, per-step history), 30 `20261201T104250Z_8115acdb` (seed 1), 31 `20261201T104244Z_5df5b019` (seed 2), 32 `20261201T104202Z_137120d3` (seed 3) / 2e6a6b9 (simulation code clean; branch `claude/phase2-vasculature`). All four simulated to 1200 h. Run 32 recorded fully. Runs 29–31 wrote every per-run record (manifest, data, DVC, run-log row, report, notebook) and then failed in the global report pack: `plot_run_comparison` only had line styles for 32 runs and these were runs 33–35. That was fixed in `analysis/` (styles now cycle), and the report pack and browser were rebuilt. Run 33 (dx 10 µm) was stopped by the researcher before recording; its label is retired.
- **Hypothesis:**
  - 29: with every hole a free boundary under Laplace–Young pressure (no void sink), sealing a cavity changes nothing, so the run-28 dump does not occur. No step removes more than 0.1 mm² of void, and no 12 h window gains more than 1000 necrotic cells.
  - 30–32: dormancy survives. Each has a Gate 1 window at D within 5 % of 1.10 mm and length within 25 % of 288 h.
- **Change vs. previous run:** `apply_tissue_flow` acts on the main body of the closed footprint; holes get Φ = γ·dt·κ like the outer edge; the enclosed-void sink is removed (2e6a6b9). The mask closing is in physical units (half-width 2·r_cell; unchanged at dx 20 µm, 7fccd58).
- **Evidence** (`docs/report/decisions/` D7):
  - 29: largest one-step hole loss 0.0076 mm² (run 28: 0.89); largest gain over any 12 h window 625 (run 28: 2076 over any 12 h window; 1811 in the 12 h after its void jump). **Dump removed.**
  - 30–32: **no dormant window on any seed** (0 h); D at 1200 h 3.194 / 3.202 / 3.199 mm; no edge-mode onset (the tumour stays round).
  - Why (run 29, per step): hole area 0.000 mm² up to 288 h, 0.014 at 336 h, then 0.210 (432 h), 1.264 (720 h), 4.868 mm² (1200 h). D leaves the plateau at 336 h, exactly when the hole opens. Core lysis empties pixels into a hole; a hole is now off the body, so its lysis drives no inward flow, and the rim keeps proliferating outward around a growing central cavity. The Greenspan balance (rim proliferation vs. necrotic volume loss pulling inward) is gone.
  - Literature (`docs/LITERATURE_NOTES.md`, 2026-12-01): [Bull2020] — equilibrium size is where rim proliferation "balances the degradation rate of necrotic material at the spheroid centre", with "a cellular flow … from the spheroid rim towards its core"; necrotic cells "continue to occupy space, but [reduce] in size" over τ̄ h.
- **Author:** Claude (draft), 2026-12-01; approved by Jacob Frusher 2026-12-01
- **Takeaway:** refuted for dormancy; the dump fix itself worked. 2.0b removed the physics that holds dormancy, and it was my proposal (Claude). The Phase 1 void sink was right in kind (necrotic volume loss pulls tissue inward); only its one-step collapse of a sealed open cavity was wrong. Next (researcher decision, options in LITERATURE_NOTES): A′ restore the sink with a rate limit (closure over τ_void), or B′ gradual necrotic shrinkage per [Bull2020] with the Phase 1 sink. 2.0a (physical closing) stays.

### 2026-12-01 — Void-collapse diagnostic: cause of the late necrosis wave (run 28)
- **run_id / git_commit:** 28 `20261201T080218Z_64d07bf7` / 19078d5 (simulation code clean). Self-recorded. Defaults, seed 1, dx 20 µm, `save_interval` 0.5 h (per-step history), snapshots every 24 h, `t_end` 1128 h.
- **Hypothesis:** the synchronous necrosis wave seen late in P and W is caused by the tissue flow closing a large enclosed void in one step. A lysis cavity open to the exterior through a channel drives no flow and grows; when the channel narrows below the 3×3 closing width, the cavity becomes enclosed void, the flow removes it in one 0.5 h step, cells pack inward, O2 at the cells drops and thousands of cells go anoxic together, dying T_nec = 6 h later. Refuted if the void does not jump and collapse before the anoxic jump, or if anoxia rises without it.
- **Change vs. previous run:** observables only: `compute_growth_metrics` adds `A_closed`, `A_enclosed`, `N_anoxic` (19078d5; no effect on dynamics). Same params as P.
- **How it was found (scratch, then recorded):**
  - Ruled out, with data from W and P snapshots: a grid-mask artefact (drop present on both grids, cell-covered area falls too); stress arrest (0 cells at σ ≥ σ_arrest); a pile of cells just above c_nec (alive cells spread over c = 0.05–0.25; ~3000 deaths need cells up to c ≈ 0.12 to go anoxic); host-bed loss (scratch replay: host-bed area −0.26 % across the event).
  - A scratch replay with per-step logging found the void jump at 1060 h; run 28 records the same trajectory through the normal runner.
- **Evidence** (`docs/report/decisions/` D6: `figures/D6.png|pdf`, `events.csv`):

  | t [h] | enclosed void [mm²] | closed footprint [mm²] | live anoxic | necrotic | proliferating |
  |---|---|---|---|---|---|
  | 1059.5 | 0.000 | 2.667 | 464 | 2649 | 1171 |
  | 1060.0 | **1.003** | 2.671 | 467 | 2647 | 1169 |
  | 1060.5 | 0.110 | **2.478** (−7.2 %) | 828 | 2646 | 1169 |
  | 1061.0 | 0.010 | 2.496 | **2567** | 2647 | 559 |
  | 1066.0 | 0.000 | 2.505 | 1810 | 2785 | 617 |
  | 1066.5 | 0.000 | 2.496 | 156 | **4458** | 615 |

  - 89 % of the 1.0 mm² void is removed in the first step, the rest in the next. No cells are lost in the collapse step, so the footprint shrinks only by compaction.
  - Necrosis follows exactly T_nec = 6 h after the anoxic jump (1060.5 → 1066.5 h): +1673 necrotic cells in one step.
  - Maps (snapshots at 1056 and 1080 h): a ring around a ~1 mm² central cavity open to the exterior through a narrow channel becomes a four-armed star with a dense centre; anoxic cells line the centre and the arm cores.
  - Code: `apply_tissue_flow` puts every enclosed-void pixel in as a full sink (`q = enclosed & ~closed`), so one explicit step removes the whole void; lysis on pixels open to the exterior drives no flow (the run H–N cleft fix), so an open cavity accumulates until it seals.
- **Author:** Claude (draft), 2026-12-01; approved by Jacob Frusher 2026-12-01
- **Takeaway:** supported. The late wave is a numerical/model artefact of two rules together: open cavities accumulate without flow, and sealed voids collapse without a rate limit. The seal moment depends on the 3×3 grid closing, which explains why the timing differs between P and W. The Gate 1 dormant window (ends ≈ 600 h) is before any such event and is unaffected. Fix decisions for the researcher: (1) closing radius in physical units (fixes grid dependence, not the dump); (2) how open cavities and void collapse should behave (needs a literature basis). Not fixed yet.

### 2026-12-01 — Grid refinement at the current defaults (run W: dx 10 µm, seed 1)
- **run_id / git_commit:** W `20261201T050448Z_93eabbce` / ef8c56d (simulation code clean; same simulation code as c9696e4). Self-recorded. A first launch (same script, commit c9696e4) was killed at 960 h by a container restart, before recording; it left no files and was relaunched from scratch.
- **Hypothesis:** the Gate 1 dormant window, its diameter and the instability onset/mode are physical, so W matches P within seed-to-seed spread (P/Q/R: window 264–312 h at D 1.10–1.11 mm, onset 528–576 h, l = 2–4). Refuted if W has no dormant window, a window or D outside that spread, or a different instability (onset outside 528–576 h or l > 4).
- **Change vs. previous run:** `domain.dx = dy` 0.02 → 0.01 mm, `Nx = Ny` 300 → 600 (same 6 mm domain); `curv_smooth` kept at 0.06 mm (physical length). Seed 1, all else as P.
- **Evidence** (`docs/report/decisions/` D5; dx 20 µm reference = P, R, U):

  | quantity | dx 20 µm (n = 3), mean ± SD [95 % CI] | W, dx 10 µm | in stated spread? |
  |---|---|---|---|
  | dormant window | 288 ± 24 h [228, 348] | 276 h (324–600) | yes |
  | D in window | 1.103 ± 0.003 mm | 1.118 mm | no, +1.4 % (see metric bias) |
  | onset, mode | 544 ± 28 h, l = 2–4 | 624 h, l = 3 | onset no (one snapshot later); mode yes |

  - **Onset resolution:** onsets are read from snapshots every 48 h (`params.time.snapshot_interval`), so 624 h is the snapshot after P's 576 h. The stated range (528–576 h) was narrower than the sampling allows, so this criterion could not distinguish a real shift from sampling.
  - **Metric bias across grids (measured):** re-projecting W's own cells onto the 20 µm grid gives a larger enclosed-area D: +1.7 % at 336 h, +7 % at 576 h, +35 % at 1152 h (2.52 vs 1.86 mm). `compute_tumor_masks` closes with a 3×3 stencil, so it bridges ~2 grid cells (40 µm at dx 20, 20 µm at dx 10) and adds a grid-cell rim. D's +1.4 % in the window is inside this bias; D after the onset (fingered edge) is not comparable across grids.
  - **Late necrosis wave (observed, cause unknown):** D falls 1.86 → 1.50 mm over 1152–1200 h. Not a mask artefact (cell-covered D falls 1.85 → 1.50, and the 20 µm projection falls too). Cell states: proliferating 1329 → 357 in one 12 h interval, then necrotic 3147 → 6202 in the next; lysis follows. P has the same synchronous wave, smaller and earlier (1104–1128 h: necrotic 2406 → 3578, D 1.79 → 1.71). Not investigated further.
- **Author:** Claude (draft), 2026-12-01; approved by Jacob Frusher 2026-12-01
- **Takeaway:** partly supported. The dormant window is grid-converged (276 h vs 288 ± 24 h), at the same plateau diameter within the metric's own grid bias, and the instability mode is unchanged (l = 3). The onset criterion failed by one snapshot, which is the measurement resolution. Two open items for the researcher: (1) the enclosed-area mask is grid-dependent (3×3 closing in grid cells) and also drives the Laplace–Young flow in `apply_tissue_flow`, so post-onset D, and possibly the flow, depend on dx; a physical closing radius would remove this. (2) The late synchronous necrosis wave needs its own diagnosis (theory to test: O2 supply collapse, e.g. host-bed occlusion). Both are model decisions, not fixed here.

### 2026-12-01 — Gamma replicates (runs X, Y: γ = 1e-4; Z, 27: γ = 3e-4; seeds 2, 3)
- **run_id / git_commit:** X `20261201T001634Z_1dbd36fd` (seed 2), Y `20261201T001515Z_49eec00d` (seed 3), Z `20261201T001321Z_1bf9238a` (seed 2), 27 `20261201T001438Z_a807d1f6` (seed 3) / c9696e4 (simulation code clean). All self-recorded.
- **Hypothesis:** the γ dose response in D2 (S 504 h at 1e-4, T 912 h at 3e-4) is not a seed-1 accident. Each replicate's dormant window lies within 25 % of the seed-1 run at the same γ, and the γ levels do not overlap. Refuted if a replicate falls outside ±25 % or the level ranges overlap.
- **Change vs. previous run:** none in code; seeds 2 and 3 at `gamma_tension` 1e-4 and 3e-4 (all other parameters as S/T).
- **Evidence** (`docs/report/decisions/` D2: `DECISIONS.md`, `stats.csv`, `anova.csv`, `figures/D2.png|pdf`):

  | run | seed, γ | dormant window | vs seed 1 | onset, mode | D at end |
  |---|---|---|---|---|---|
  | X | 2, 1e-4 | 516 h (300–816) | +2 % | 720 h, l = 2 | 1.38 mm |
  | Y | 3, 1e-4 | 600 h (300–900) | +19 % | 768 h, l = 2 | 1.32 mm |
  | Z | 2, 3e-4 | 900 h (300–1200, to the end) | −1 % | none | 1.03 mm |
  | 27 | 3, 3e-4 | 888 h (312–1200, to the end) | −3 % | none | 1.04 mm |

  - Per level, dormant window, mean ± SD (95 % t-CI), n = 3: γ 3e-5 288 ± 24 h [228, 348]; γ 1e-4 540 ± 52 h [410, 670]; γ 3e-4 ≥ 900 ± 12 h [870, 930], all three censored at 1200 h.
  - One-way ANOVA over γ = 3e-5, 1e-4, 3e-4: F(2, 6) = 246.4, p = 1.7e-6 (checked by hand: SSB 567 648, SSW 6 912). γ = 0 (V, single run, 12 h) is excluded from the test and named in DECISIONS.md.
  - Ranges do not overlap: 264–312 h, 504–600 h, 888–912 h.
  - D in window is γ-independent: 1.10, 1.09, 1.08 mm. γ sets how long the plateau holds, not where it sits.
  - Onset follows the window: 544 ± 28 h, 720 ± 48 h, none by 1200 h at 3e-4 (max A_l stays below 0.1).
- **Author:** Claude (draft), 2026-12-01; approved by Jacob Frusher 2026-12-01
- **Takeaway:** supported. Dormancy length rises with γ well beyond seed spread (p ≈ 2e-6), with the plateau diameter fixed at ≈ 1.1 mm. Caveat: γ = 3e-4 is fully right-censored, so its mean is a lower bound and the true effect is larger; resolving it needs runs longer than 1200 h at that level. Next: grid check W (D5), then the shed-cell and mode-phase metrics.

### 2026-11-30 — Main-body-only tissue flow (run U = Q re-run) and γ = 0 shedding diagnostic (run V)
- **run_id / git_commit:** U `20261130T211319Z_5df5b019`, V `20261130T211903Z_b5e776c2` / 58bc3a4 (simulation code clean). Both self-recorded. A first attempt of both (commit 209644e) simulated fully but stopped recording at the DVC step (`dvc` not on PATH). Its partial folders were deleted unregistered and both runs repeated, with the same final D (1.944 / 2.074 mm), as expected for deterministic runs.
- **Hypothesis:**
  - U: the run Q crash came from shed cells pushed as Laplace–Young islands. With the flow on the main body only, the trajectory equals Q until the first shed cell (≈ 576 h) and the run completes 1200 h. Refuted if it crashes, or differs from Q before any cell is shed.
  - V: shedding fell with γ, so cells detach by pinch-off of the edge fingers that surface tension damps. At γ = 0, cells shed more and earlier than Q and stay near the rim. Refuted if γ = 0 sheds none, or fewer/later than Q.
- **Change vs. previous run:**
  - `apply_tissue_flow` acts on the largest component of the enclosed mask only (new `src/abm/largest_component.m`); cells off it get no flow.
  - `step_simulation` ends with a domain check (`project_cells_to_grid`), so a step that moves a cell out fails itself. Found by `test_run_snapshot_series`: the runner could commit such a state as "last good". No effect on U/V, whose cells stay inside.
  - V: `gamma_tension` 3e-5 → 0.
- **Evidence:**
  - U: snapshots bitwise-equal to Q up to 528 h; first difference at 576 h, the snapshot where Q has its first isolated cell. Completed 1200 h, D = 1.94 mm, max distance from centre 1.42 mm (Q at crash: 3.3 mm). Isolated cells (no neighbour within 2 diameters): first at 624 h, 17 at the end (Q 261). Gate 1 window unchanged: 264 h (300–564 h) at D 1.10 mm, passes.
  - Replay of Q's crash step with the fix: no NaN; shed cells move 0 µm median (max 0.6); main-body max kick 21.6 → 1.9 µm, the γ = 0 value (1.8).
  - V: first isolated cell at 480 h (Q 576 h), 20 at the end, max distance 1.75 mm. No dormant plateau in band: longest window 12 h (588–600 h, D 1.53 mm), Gate 1 fails. D = 2.07 mm at 1200 h.
- **Author:** Claude (draft), 2026-11-30; approved by Jacob Frusher 2026-12-01
- **Takeaway:** U supported: the fix removes the crash and changes nothing before the first shed cell, so runs P, R, S, T and Q's Gate 1 window stand. V supported in part: γ = 0 sheds earlier (480 vs 576 h), so cells detach by finger pinch-off, which surface tension delays; it does not shed *more* (20 at the end vs U's 17, the fair comparison now that islands no longer drift). New: without surface tension there is no dormant plateau at all (Gate 1 fails), so in this model γ is what makes the avascular dormancy. Next: researcher review of these entries; then the grid-refinement seed replicates at the new defaults.

### 2026-11-30 — New defaults (adhesion 0.1/0.2, γ = 3e-5) with seed replicates; larger γ (runs P, Q, R = seeds 1–3; S: γ = 1e-4; T: γ = 3e-4)
- **run_id / git_commit:** P `20261130T185717Z_8115acdb`, Q `20261130T185500Z_5df5b019` (**crashed** at 1135 h), R `20261130T185726Z_137120d3`, S `20261130T185544Z_355274eb`, T `20261130T185629Z_37f1fb8b` / 1788e5d (simulation code clean). All self-recorded.
- **Hypothesis:**
  - (i) With the run-I adhesion reverted (0.1/0.2, normal packing), γ = 3e-5 and the cleft-robust flow, the tumor first plateaus in band (≈ 1.1 mm, as in run G before its instability) and shows a Gate 1 dormant window (D 1–2 mm, |dR/dt| < 0.2 µm/h for ≥ 200 h) on all three seeds. The later instability onset time and mode are similar across seeds.
  - (ii) Larger γ damps the surviving long-wavelength modes (l = 2–3, damping ∝ γ·l(l² − 1)/R³), so S and T stay dormant longer, and T may stay near-round to 1200 h. Both are below the explicit-step bound (3.7e-4).
  - Refuted if a seed has no dormant window, if dormancy does not lengthen with γ, or if S/T show step artefacts (high-mode oscillation).
- **Change vs. previous run:**
  - adhesion back to `eps_adh` 0.1, `beta_adh` 0.2;
  - default γ = 3e-5;
  - free-boundary lysis no longer drives flow (cleft fix);
  - explicit-step guard;
  - Gate 1 is now a dormant window (`compute_dormant_window`, `params.gate`; SPEC §6 amended).
- **Evidence** (`compute_dormant_window` with `params.gate`; onset = first snapshot with max_l A_l > 0.1, A_l as returned by `compute_edge_modes`, already relative to R; corrected 2026-11-30, see note below):

  | run | seed, γ | dormant window | D in window | onset, mode | D at end |
  |---|---|---|---|---|---|
  | P | 1, 3e-5 | 312 h (300–612) | 1.10 mm | 576 h, l = 4 | 1.80 mm |
  | Q | 2, 3e-5 | 264 h (300–564) | 1.10 mm | 528 h, l = 3 | 1.87 mm (crash 1135 h) |
  | R | 3, 3e-5 | 288 h (300–588) | 1.11 mm | 528 h, l = 2 | 1.64 mm |
  | S | 1, 1e-4 | 504 h (312–816) | 1.10 mm | 672 h, l = 2 | 1.37 mm |
  | T | 1, 3e-4 | 912 h (288–1200, to the end) | 1.08 mm | none (max A 0.013) | 1.02 mm |

  - No step artefact in T: A8 ≤ 0.009 throughout, near-round to 1200 h.
  - **Lattice check (mode-4 phase):** a grid bias would lock mode 4 to the axes, giving |sin 4φ| → 0; random phase gives 0.64. Measured over every snapshot with A4 > 0.02 in P, Q, R, S, U, V: mean 0.63, n = 94, none below 0.2. No grid alignment. Max A4: P 0.35, Q 0.20, R 0.28, S 0.25, T 0.013.
  - **Correction, 2026-11-30:** the first draft of this entry divided `compute_edge_modes`' A (already A/R) by R again, which inflated the amplitudes by 1/R. The onsets in the table were 528/480/432/576 h and are corrected above. Same metric for the next entry: U 528 h, l = 3; V 384 h, l = 6.
  - **Q crash, proven by replay of the last good state (t = 1135 h):**
    1. `accumarray` failed in `find_neighbor_pairs` because one position was NaN.
    2. The NaN came from `apply_tissue_flow`. κ and P are finite, but `interp2` returned NaN for one cell at y = 0.0075 mm, outside the cell-centre grid (≥ 0.01 mm). That is the domain edge, 2 mm from the tumor body.
    3. That cell was one of **502 isolated single cells**, shed from the rim from t ≈ 960 h. They sit ≈ 5 cell diameters apart (median nearest neighbour 0.106 mm) and are all proliferating in high O2.
    4. All 502 are inside the `enclosed` mask: morphological closing keeps a lone cell's pixel, so each becomes a tiny tumor island with its own Laplace–Young boundary.
    5. Replayed step: flow moves them 5.1 µm median, 33 µm max, at γ = 3e-5, and 0.000 / 0.3 µm at γ = 0. The main body moves 0.34 µm median, but up to 21.6 µm with γ against 1.8 µm without. So the γ term carries detached cells away; with κ from the smoothed mask, islands feel their neighbours' curvature and get a net push, which a closed body should not.
  - Isolated cells (no neighbour within 2 diameters), first time / count at end: Q 576 h / 261, R 624 h / 89, P 720 h / 42, S 912 h / 6, T never / 0. So shedding *falls* with γ. γ moves shed cells but does not detach them; what detaches them is not yet shown (no γ = 0 run exists at the current settings).
- **Author:** Claude (draft), 2026-11-30; approved by Jacob Frusher 2026-12-01
- **Takeaway:** (i) supported: every seed has a Gate 1 dormant window, 264–312 h at D ≈ 1.10 mm, followed by an instability (onset 528–576 h, l = 2–4, so the mode varies with seed). (ii) supported: dormancy lengthens with γ (≈ 290 → 504 → 912 h), and T stays round and dormant to the end with no step artefact. Q **crashed** at 1135 h: a shed single cell, carried by surface-tension flow, reached the domain edge, where `interp2` gives NaN. The root cause is in the model, not the edge: lone cells count as tumor islands in the Laplace–Young flow and are pushed by their neighbours' smoothed curvature. Fix is a researcher decision. Open: what sheds cells at small γ.

### 2026-11-30 — Surface tension sweep (runs M: γ = 3e-6, N: γ = 1e-5, O: γ = 3e-5 mm³/h)
- **run_id / git_commit:** M `20261130T153456Z_585129d4` (crashed), N `20261130T153657Z_ed3563df` (crashed), O `20261130T155413Z_a7bffdad` (completed) / d0203b0 (simulation code clean). All self-recorded.
- **Hypothesis:** the physical edge instability (mode l ≈ 5 at R ≈ 0.4 mm, e-folding ≈ 80 h, runs K/L) is opposed by a Laplace–Young boundary pressure P = γκ ([Greenspan1976]), which damps mode l at γ·l(l² − 1)/R³ (×0.68 for l = 5 after curvature smoothing). Estimated γ_c ≈ 1e-5 mm³/h. Prediction: M still fingers, N marginal, O stays near-round, avoids the cleft crash and plateaus in 1–2 mm. Refuted if O fingers or crashes, or if grid-aligned modes grow.
- **Change vs. previous run:** new `compute_boundary_curvature.m` (σ = 0.06 mm); `solve_tissue_pressure.m` takes P_out = γ·dt·κ; `apply_tissue_flow.m` runs whenever γ > 0. Physics otherwise as run K (dx 20 µm; adhesion still 0.5/0.5 from run I).
- **Evidence (`compute_edge_modes`, `docs/report/figures/comparison_edge_modes.png`):**
  - Crash time rises with γ: K 433.5 h, M 527 h, N 584.5 h. O completed 1200 h.
  - Dominant mode falls with γ: K and M l = 5; N l = 4 and 3 (both reach ≈ 0.31 by 528 h); O l = 3 (A3 0.016 → 0.24, 336 → 912 h), then l = 2.
  - O is near-flat at D ≈ 0.79–0.80 mm from 336 to 768 h. It then grows to D = 1.048 mm at 1200 h (late dR/dt ≈ 0.5 µm/h) as roughness climbs to 0.74 (elongating, starting to split).
  - A8 ≤ 0.05 in every run, so no grid-locked growth. N's mode 4 may carry some lattice bias (unresolved).
  - O's packing is 0.65× contact distance (adhesion 0.5/0.5), which is why the early plateau sits at ~0.79 mm, below the band.
- **Takeaway:** partially supported, mostly refuted. Surface tension works as theory says: it damps short wavelengths (∝ l(l² − 1)), so the instability moves to longer wavelengths (l = 5 → 4 → 3 → 2) and starts later (crashes 433 → 527 → 585 h → none). But the long-wavelength modes are barely damped (l = 2: 6 vs l = 5: 120), so no tested γ gives a stable round dormant tumor. γ_c was estimated for l = 5 only, which was wrong. Two crashes (M, N) have the same cleft-to-core diagnosis as H/J/K/L. Next:
  - (b) make the flow robust to clefts reaching the core (done in the next commit: sinks open to the exterior drive no flow; run K's crash state now steps past its crash);
  - restore adhesion (0.1/0.2), whose packing shrinks the plateau below the band;
  - check explicit-step stability before trying larger γ (surface-tension relaxation is stiff ∝ l³/R³);
  - Gate 1 itself may need redefining, since this model may have no stable round plateau — researcher decision.
- **Author:** Claude (draft), 2026-11-30; approved by Jacob Frusher 2026-12-01

### 2026-11-30 — Grid refinement: is the edge fingering a grid artefact? (runs K = dx 20 µm, L = dx 10 µm, both crashed)
- **run_id / git_commit:** K `20261130T142416Z_66c2a280`, L `20261130T145925Z_72dcb4eb` / ecccc56 (simulation code clean). Both crashed and recorded themselves (first self-recorded crashes).
- **Hypothesis:** H_grid: with no surface tension, lap P = q with P = 0 on the boundary is ill-posed, so the finger size is set by the grid; halving dx would roughly double the dominant mode number at matched radius. H_phys: the fingers are a diffusional (nutrient-limited) instability with a physically selected wavelength; the dominant mode would match within noise.
- **Change vs. previous run:** physics as run J, except host-bed regression now uses the closed tissue footprint (`update_host_bed.m`). That removes a resolution-dependent O2 leak: 7.6 % vs 2.9 % host bed inside the tumor at 24 h before the fix, 0.8 % vs 1.2 % after. K: dx 20 µm; L: dx 10 µm (600² grid); all else identical.
- **Evidence (`src/metrics/compute_edge_modes.m`, `docs/report/figures/comparison_edge_modes.png`):**
  - Diameter matches to ≤ 1.5 % up to 336 h (e.g. 0.766 vs 0.762 mm at 192 h).
  - Dominant edge mode is **l = 5 on both grids** at 240–336 h, at R ≈ 0.38–0.40 mm (wavelength ≈ 2πR/5 ≈ 0.48 mm ≈ 5 O2 diffusion lengths).
  - A5 grows 0.033 → 0.109 (K) and 0.030 → 0.151 (L) between 240 and 336 h. The high modes (A8, A10) stay ≲ 0.02–0.05 on both.
  - Both crashed on `solve_tissue_pressure:sinkOutside` once clefts reached the core: K at 433.5 h, L at 392.5 h (last good states).
  - Across all runs with snapshots (E, G, H, K, L), mode 5 grows exponentially at similar rates from ~150–250 h, whichever drift or flow model is used.
- **Takeaway:** H_grid refuted, H_phys supported (one seed per grid, no replicates). The edge fingering is a physical, wavelength-selecting instability of this model, not a grid artefact. My own uniform-sink dispersion relation (`docs/LITERATURE_NOTES.md`) is therefore wrong for this model: it predicted grid-scale growth. The real instability is driven by O2-limited proliferation at the rim, which that derivation left out. Both crashes have the same diagnosis as runs H and J (a cleft reaches the necrotic core, the core becomes exterior, lysis sinks fall outside the mask). The open decision is no longer "artefact or physics" but how to treat a physical instability: add surface tension (cell–cell adhesion, P = γκ) as a physical parameter that sets a stability threshold, and/or make the flow robust to clefts reaching the core.
- **Author:** Claude (draft), 2026-11-30; approved by Jacob Frusher 2026-12-01

### 2026-11-30 — Hard-core repulsion + strong adhesion (run J, crashed)
- **run_id / git_commit:** `20261130T123220Z_92068ce4` / e04f64b (clean). Crashed. Registered by hand from a reproduced crash state, because it predates self-recording crashes.
- **Hypothesis:** with a hard core (repulsion fraction min(k_rep·(contact/d)², 1)) the run I adhesion (eps 0.5, beta 0.5) no longer implodes the tissue, so it can act as surface tension. The edge stays round (roughness ≲ 0.1 to 1200 h), no cleft reaches the core, and D plateaus in 1–2 mm with |dR/dt| < 0.2 µm/h. Refuted if clefts or the crash recur, or if stress arrest dominates again.
- **Change vs. previous run:** `compute_solid_stress.m` repulsion stiffens as centres approach (hard core). Adhesion stays at 0.5 / 0.5.
- **Evidence (fig 12 and probe_J.m in the run folder):**
  - The implosion is fixed: no stress arrest at any snapshot, cells at 0.63–0.69× contact.
  - Near-plateau at D ≈ 0.80 mm (240–288 h), below the band. Denser packing cut cell O2 to ≈ 0.13.
  - From 288 h the edge fingered: roughness 0.03 → 0.27, perimeter 1.87×, six bumps, then deep slots.
  - Crash at 410 h (last good state): `solve_tissue_pressure:sinkOutside`. A slot reached the necrotic core, the core became exterior to the mask, and lysis sinks fell outside it. Last D = 0.960 mm, dR/dt = 0.49 µm/h.
- **Takeaway:** refuted, and the crash diagnosis is the same as run H: fingering clefts reach the core and the Darcy sink then falls outside the tumor mask. Cell adhesion, even with a hard core, does not stop the edge fingering; it only shrinks the pre-fingering plateau (0.80 mm, below the 1–2 mm band). Next: a continuum surface-tension boundary condition, or treat fingering as real physics. Decision pending with the researcher.
- **Author:** Claude (draft), 2026-11-30; approved by Jacob Frusher 2026-12-01

### 2026-11-30 — Stronger cell adhesion against edge fingering (run I)
- **run_id / git_commit:** `20261130T114432Z_92068ce4` / f06a157 (clean). Recorded by the enforced runner.
- **Hypothesis:** the clefts in runs G and H come from a free boundary with no surface tension. Cell–cell cohesion ([Drasdo2005] adhesion form) acts as surface tension at the scale of the cells, so with stronger adhesion the edge stays round (roughness ≲ 0.1 to 1200 h), no cleft reaches the core, and D plateaus in 1–2 mm with |dR/dt| < 0.2 µm/h. Refuted if clefts or the sink-outside-mask crash recur.
- **Change vs. previous run:** `abm.eps_adh` 0.1 → 0.5, `abm.beta_adh` 0.2 → 0.5. Darcy tissue flow unchanged.
- **Evidence:**
  - The tumor compacted from D = 0.30 to 0.22 mm by 96 h, then sat at 0.275 mm (late dR/dt 0.002 µm/h).
  - Median nearest-neighbour distance fell to 3–7 µm against a 20 µm contact distance (~85 % overlap).
  - Median stress was 9–10 kPa against σ_arrest = 6 kPa, so 82–84 % of cells were stress-arrested.
  - Mean O2 at cells was 0.11–0.19; almost all cells were hypoxic.
- **Takeaway:** the fingering hypothesis is **untested**. Run I is mechanically pathological, not a test of the edge. Linear-spring repulsion has no hard core, so with long-range adhesion the many attracting neighbours outweigh the few repelling ones and the tissue implodes. Model decision pending with the researcher: stiffen repulsion (Hertz-like, as in [Drasdo2005]) before re-testing adhesion, or a milder adhesion setting.
- **Author:** Claude (draft), 2026-11-30; approved by Jacob Frusher 2026-12-01

### 2026-11-30 — Darcy tissue flow replaces centroid drift (run H, crashed)
- **run_id / git_commit:** `20261130T110829Z_88e1b760` / 480f630 (clean). Crashed run, registered retroactively.
- **Hypothesis:** if the lobing in run G is an artefact of pulling every cell toward one centroid, a shape-agnostic pressure-driven flow ([Greenspan1976]: lap P = q, P = 0 on the free boundary, u = −grad P) keeps the tumor near-round and the plateau holds. If the lobes persist, they are fingering, i.e. real model physics.
- **Change vs. previous run:** `apply_lysis_drift.m` replaced by `src/pde/solve_tissue_pressure.m` + `src/abm/apply_tissue_flow.m` (same sinks: lysis losses + enclosed voids).
- **Evidence (fig 11 in the run folder):**
  - The tumor grew *faster* than G: D = 1.257 mm at 432 h vs 1.087 mm.
  - Deep empty clefts cut in from outside between lobes from about 384 h. At 452 h one reached the necrotic core, so the core became exterior to the flood-fill mask.
  - Crash at 452.0 h: 2 of 1201 lysis sinks fell outside the mask, at r ≈ 0.09 mm (near the core, not at the outer edge).
- **Takeaway:** refuted. The lobes are not a centroid-drift artefact: shape-agnostic Darcy flow makes them worse. Working theory, not yet tested: Darcy flow with P = 0 and no surface tension is the classic unstable (Saffman–Taylor-type) setup, so a cell-adhesion surface-tension boundary condition is the candidate fix. Model decision pending with the researcher.
- **Author:** Claude (draft), 2026-11-30; approved by Jacob Frusher 2026-12-01

### 2026-11-30 — Void-closing drift, fixed (run G)
- **run_id / git_commit:** `20261130T104228Z_88e1b760` / 271f1c2 (clean). First run logged by the runner itself.
- **Hypothesis:** with voids refilled and no degenerate collapse, the cavity stays closed and growth arrests at D in 1–2 mm.
- **Change vs. previous run:** cells pushed inside the central r_cell disk keep their angle and radial order.
- **Evidence (analysis/ in the run folder, fig 10 vs run E):**
  - The cavity stays at 23–55 µm (E: 342 µm).
  - Near-plateau at D ≈ 1.08–1.09 mm from 384 to 528 h (dR/dt 0.01–0.04 µm/h).
  - Edge roughness then grows to 0.33 (E: 0.16) and the tumor splits into three lobes (816 h), then two (1200 h).
  - D peaks at 1.256 mm (912 h), then shrinks to 1.188 mm. Late dR/dt is −0.164 µm/h.
- **Takeaway:** the cavity mechanism is confirmed and fixed. On its numbers, Gate 1 now passes (D in band, |dR/dt| < 0.2). But the late shape is lobed, far from the near-circular geometry the centroid-radial drift assumes (valid only while roughness ≲ 0.1, i.e. before ~600 h). Open: is the lobing real diffusion-limited fingering or an artefact of the centroid drift?
- **Author:** Claude (draft), 2026-11-30; approved by Jacob Frusher 2026-12-01


### 2026-11-30 — Void-closing drift (run F, crashed)
- **run_id / git_commit:** `20261130T101959Z_88e1b760` / d3d3122 (clean). Crashed run, registered retroactively.
- **Hypothesis:** if the inward flow also refills enclosed voids (incompressible tissue, [Greenspan1972]), the central cavity cannot persist, the shell stops expanding, and growth arrests (dR/dt < 0.2 µm/h) at D within 1–2 mm.
- **Change vs. previous run:** `apply_lysis_drift.m` adds enclosed-but-empty grid cells (`compute_tumor_masks.m`) to the lost area it refills.
- **Evidence:**
  - From 336 to 432 h, dR/dt was 0.06 µm/h, vs 0.17 µm/h in run E. The cavity closed to 14 px.
  - Crashed at t = 449.5 h with coincident cell centres. The 3 innermost necrotic cells sat inside that small void, A_in exceeded πr², and all three mapped to the centroid.
- **Takeaway:** the mechanism works; the drift had a degenerate edge case. Fix: cells pushed inside the central r_cell disk keep their angle and radial order. Rerun as run G.
- **Author:** Claude (draft), 2026-11-30; approved by Jacob Frusher 2026-12-01


### 2026-11-30 — Cavity diagnosis (run E + split)
- **run_id / git_commit:** `20261130T100431Z_88e1b760` / cd9364b (clean)
- **Hypothesis:** the re-acceleration after ~550 h in run D comes from either a thickening hypoxic band or edge roughening.
- **Change vs. previous run:** none; run D rerun with 48 h snapshots (bit-for-bit identical to D).
- **Evidence:**
  - Viable band, rim depth and rim O2 are constant after 200 h.
  - The cavity grows 0.32 µm/h from ~240 h, about the same rate as the outer edge.
  - 48 h split of the cavity-edge change: lysis removal +27.1 µm, drift −3.7 µm, centroid −9.0 µm.
- **Takeaway:** both theories refuted. The drift conserves an existing void, so dissolving necrotic layers grow it. Fix → run F.
- **Author:** Claude (draft), 2026-11-30; approved by Jacob Frusher 2026-12-01


### 2026-11-30 — Area budget and rim geometry (from run D end state)
- **run_id / git_commit:** `20261130T100434Z_88e1b760` / cd9364b (clean)
- **Hypothesis:** the proliferating rim is thicker than slab theory, so births outrun lysis.
- **Change vs. previous run:** none (48 h continuation and analysis; figures 1–7 attached).
- **Evidence:**
  - Rim depths match slab theory (40 vs 35 µm proliferating, 268 vs 253 µm viable).
  - Edge O2 is 0.36, not the assumed 0.8.
  - Lysis = 90 % of births.
  - Perimeter is 1.18× a circle's and steady.
- **Takeaway:** thick-rim theory refuted. The earlier Greenspan estimate (D ≈ 1.44 mm) used the wrong edge O2; with the measured value it gives D ≈ 0.85 mm.
- **Author:** Claude (draft), 2026-11-30; approved by Jacob Frusher 2026-12-01


### 2026-11-30 — Anoxia-timer diagnostic
- **run_id / git_commit:** control `20261130T100432Z_88e1b760` / cd9364b (clean); variant `20261130T100433Z_88e1b760` / cd9364b (dirty: accumulating timer)
- **Hypothesis:** resetting the anoxia timer on re-oxygenation stalls necrosis near c ≈ c_nec.
- **Change vs. previous run:** variant never resets `hyp_time`; both runs restart from the run D end state for 200 h.
- **Evidence:** late dR/dt is 0.316 vs 0.315 µm/h, D is identical, and necrotic count is only +3 %.
- **Takeaway:** refuted; the timer rule is unchanged.
- **Author:** Claude (draft), 2026-11-30; approved by Jacob Frusher 2026-12-01


### 2026-11-30 — Gate 1 plateau debugging, runs A–D (avascular baseline, p_sprout = 0)
- **run_id / git_commit:**
  - A `20261130T100426Z_88e1b760` / 2fda540
  - B `20261130T100427Z_88e1b760` / 6615781
  - C `20261130T100428Z_88e1b760` / f3b1acf
  - D `20261130T100430Z_88e1b760` / c0be156
  - All clean. Registered after the fact from worktrees at those commits.
- **Hypothesis:** an O2-limited spheroid with necrotic lysis plateaus at D ≈ 1–2 mm.
- **Change vs. previous run:**
  - A: area-fraction host occlusion.
  - B: binary per-step occlusion.
  - C: persistent `host_bed` [Holash1999].
  - D: Greenspan inward drift after lysis, and `R_eff` from enclosed area.
- **Evidence:**
  - A: D = 5.39 mm at 1152 h; core c = 0.08 > c_nec; 18 % of host O2 supply entered the core.
  - B: D = 4.07 mm; 20 % of core grid cells were empty; O2 rose toward the centre (0.23 vs 0.065 at the rim).
  - C: hollow ring (cells only at r = 1.38–2.25 mm).
  - D: D = 1.65 mm, but late dR/dt = 0.42 µm/h.
- **Takeaway:** each run exposed a missing mechanism, not a tuning problem. D is in the band but still growing.
- **Not registered:** the initial 200 h probe (P_host = 50) saved no files.
- **Author:** Claude (draft), 2026-11-30; approved by Jacob Frusher 2026-12-01
