# Research plan: answering RQ1–RQ3 on the final model

Status: Claude draft, 2026-12-02. Researcher decisions of 2026-12-02 are marked **Decision**; those of 2026-12-04 are in the standing table.
Nothing here runs until the readiness gate (§1) passes. Every run goes through `experiments/`, with a
hypothesis and an EXPERIMENT_LOG entry approved by the researcher (`docs/RUN_RECORDS.md`).

Research questions (report, Chapter 1):

- **RQ1** Does an avascular plateau emerge from coupled transport, cell rules and tissue mechanics
  without a size threshold, and what sets its size?
- **RQ2** What sets how long the plateau lasts, and how does it end without vessels?
- **RQ3** Under which conditions does angiogenesis end the plateau before it ends by itself, what
  follows, and how does growth after the switch scale with the dimensionless groups?

Standing decisions used throughout:

| Item | Decision |
|---|---|
| Seeds | **3 per point; 5 at the headline points** (final-model defaults, γ rerun) |
| Horizon | **1200 h**; plateaus still open are right-censored (Kaplan–Meier, log-rank) |
| Parallelism | **4 runs at once, 1 BLAS thread each, records written under a lock file** (`PERFORMANCE_PLAN.md`) |
| τ_void | **Stays tied to lysis** (τ_void = 1/k_lys) in every sweep |
| Old runs | **Headline results are rerun on the final model**; runs 35–46 go to Appendix B as history |
| Ablations | **Each new mechanism is switched off once at the defaults** (avascular and vascular, 3 seeds each) |
| Scaling target | Switch-delay collapse (primary), regime boundaries (primary), post-switch growth exponent (secondary; limited by the domain) |
| Pruning threshold | **wss_crit becomes a map axis** if E9 shows it changes the regime |
| Map axes | **Stage A: vessel gap/ℓ_VEGF × p_sprout/K_v**, then σ_collapse |
| Validation | **Published data**, each source verified against its DOI record before it is cited |
| Plateau test | **Band-free** (2026-12-04): \|dR/dt\| < 0.2 µm/h for ≥ 200 h with no size band; the 1–2 mm gate is reported beside it. Ablation A3 (k_reg = ∞) holds a plateau at D = 1.00 mm, on the gate's lower edge |
| Model for RQ1 and RQ2 | **k_reg = ∞** (2026-12-04): E4 (avascular), E5, E5b, E6, E6b and E8a run with the host bed lost at once, where A3 shows a plateau; the default model with co-option (no plateau) carries RQ3 |
| Map A gap | **From the edge at t_ref = 408 h** (2026-12-04), on the default model: parents at R_ref + g from the centre, R_ref = 1.03 mm (mean R_eff at 408 h, runs 47–51), as `analysis/collect_sweep_results.m` computes g per run |
| Where runs go | **Both** (2026-12-04): this cloud container for runs 57–89 and the short avascular blocks, kept up by check-ins; the researcher's Windows PC for the maps (`docs/RUN_ON_WINDOWS.md`) |

---

## 1. Readiness gate (the model is "good")

**Decision:** all of the following, in this order.

### 1.1 Phase 3 carry-overs (`docs/PHASE3_PLAN.md` §3.0–3.1)
1. 8 mm domain (400² at dx 20 µm) for all new runs.
2. O2 supply weighted by vessel radius, r_eff/r0_vessel ([Owen2009] Eq. 5, the 2πR factor), plus a
   science test that a 4 µm sprout supplies 0.4× a 10 µm parent.
3. VEGF uptake by vessels and tip cells in `step_vegf_pde` ([Owen2009] VEGF consumption), plus a
   science test of the steady profile next to an absorbing line.
4. Seal-flicker filter on the enclosed mask (hysteresis over two samples), so the late size is not
   driven by bays that seal and reopen.
5. Observables in `src/metrics/`:
   - plateau without the size band;
   - edge-mode amplitudes A_l(t) saved in `history` every 12 h, not only in the 48 h snapshots (needed for RQ2 growth rates);
   - shed cells;
   - birth and death rates (moved from `analysis/compute_birth_death_balance.m`);
   - `compute_dimensionless_groups.m` and `classify_switch_regime.m`.

### 1.2 New mechanisms (**Decision:** all four; 2026-12-02: three built, fitted adaptation dropped, see status below)
Each mechanism needs, in order: a verified literature basis (abstract or full text read; DOI checked),
a parameter with units in `default_params.m` and `PARAMETER_TABLE.md`, an on/off switch for the ablation,
a unit test of every branch, a science test against an analytical limit, and one smoke run.

| Mechanism | Rule (proposed) | Science test | Bears on |
|---|---|---|---|
| Apoptosis of viable cells | Proliferating and hypoxic cells die at rate k_apo, entering the necrotic/lysis path | With O2 saturated and no crowding, N(t) = N0·exp((ln2/T_cycle − k_apo)t) | RQ1 (β), RQ2 (Cristini's apoptosis/mitosis group) |
| O2-dependent cell cycle | Cycle progress per step scales with c/(c + K_cyc), so cycles slow as oxygen falls, replacing the fixed 24 h | Doubling time at constant c matches T_cycle·(c + K_cyc)/c | RQ1 (rim birth density) |
| Host-vessel co-option and regression | Host-bed supply under the tumour mask decays at rate k_reg once cells cover it (and parent segments inside the tumour can regress) | Covered host supply decays exponentially at k_reg; uncovered supply is unchanged | RQ1 (plateau supply), RQ3 (switch timing) |
| Fitted radius adaptation | `relax_vessel_network` with a [Pries2001]-fitted parameter set and the conducted stimulus | Existing adaptation tests plus a conducted-stimulus test on a bifurcation | RQ3 (boom and bust) |

The literature for k_apo, K_cyc and k_reg is to be found and verified. No value or citation is added
until it is checked. Values without a source are labelled `[Assumed — Phase Sweep Range]`.

**Literature check (2 Dec 2026):**
- Alarcón et al. 2003 (J Theor Biol 225:257, DOI 10.1016/S0022-5193(03)00244-3), cell rules in §3.1 read: cells below an
  O2 threshold go quiescent and the cycle length is fixed. It gives no rate law for an O2-dependent cycle,
  and no apoptosis rate. So it does not supply K_cyc or k_apo.
- [Holash1999] (abstract): co-opted host vessels regress, and the tumour becomes secondarily avascular.
  This is a qualitative basis for the regression rule only. The abstract gives no time scale.
- [Holmgren1995]: dormancy as proliferation balanced by apoptosis. Qualitative basis for k_apo.
- Macklin et al. 2012 (DOI 10.1016/j.jtbi.2012.02.002) has a calibrated apoptosis rate. Its parameter table was not
  reachable, so it is not cited.
- Outcome: k_apo, K_cyc and k_reg take the §6 defaults, labelled `[Assumed — Phase Sweep Range]`. The
  qualitative rules cite [Holmgren1995] and [Holash1999].

**Implementation status (2 Dec 2026):**
- Apoptosis: `src/abm/apply_apoptosis.m`, on by default (k_apo = 2.9e-3 /h); unit test + `test_apoptosis_decay`
  (survivors follow exp(−k t), 0.2 sd). The planned N(t) = N0·exp((ln2/T − k)t) test was replaced by this one:
  synchronous division makes N(t) a staircase, so the hazard is tested directly.
- O2-dependent cycle: in `update_cell_states`, speed c/(c+K_cyc) **scaled to 1 at c_blood**, so T_cycle keeps
  its meaning at full O2 and the calibrated k_lys and γ are not shifted. **Decision (researcher, 2026-12-02): keep
  the scaling**; the cycle at c = c_hyp runs at 0.625× full speed (not the 0.5× of the §6 wording). `test_o2_cell_cycle`
  checks the division time at c = 0.3, 0.5, 1 to within one dt.
- Host co-option and regression: `update_host_bed` now decays covered bed at k_reg = 1/168 /h (k_reg = Inf
  is the old immediate rule). Parent-segment regression inside the tumour is **not** implemented: it would cut the
  network's inlet and outlet. **Decision (researcher, 2026-12-02):** left out and reported as a limitation.
  **Decision (researcher, 2026-12-02): k_reg stays 1/(7 d)** and is tested by E11 (§4.3); it becomes a map axis
  only if E11 changes the regime, as for wss_crit.
- Fitted radius adaptation (Pries2001 with conducted stimulus): **dropped. Decision (researcher, 2026-12-02).**
  Reasons: (1) [Pries2001]'s metabolic and conducted signals are driven by intravascular PO2
  (J_m grows along a segment by L_s(1 − PO2/PO2,ref); S_m = log[1 + J_m/(Q + Q_ref)]; J_c = Σ(J_c,down + S_m)·exp(−L_s/L),
  p. H1018), which this model does not track, so a faithful version needs a new intravascular O2 layer; a
  tissue-c proxy would be our own law, not Pries'. (2) Pries' fitted values (Table 1) belong to that full law
  (k_m and Q_ref scale a different S_m), so they cannot be put into Owen's reduced law. (3) PHASE2_PLAN 2.11b
  showed that Owen's adaptation does not change the boom and bust (sprouts stay 6–200× below the pruning
  shear) and costs 16–30 s per step against ~1 s. Owen's reduced adaptation stays implemented and tested
  outside the time step (2.11b). The boom-and-bust robustness check uses E9 (wss_crit) alone. Reported as a
  limitation.
- **Observed (2 Dec 2026, unrecorded probe, small test domain):** with k_reg = 1/(7 d) a 0.3 mm spheroid has
  no hypoxic cells, no VEGF and no sprouts in its first 20 h (min c 0.31); with k_reg = Inf it has 449 hypoxic
  cells and 332 sprout nodes. Co-option therefore delays hypoxia, and with it the switch, by up to ~1/k_reg.
  The k_reg default is assumed, so the baseline should report this, and k_reg may need to be a map axis.
- Smoke run (unrecorded, 2 Dec 2026): defaults at 8 mm with p_sprout 0.02, 48 h in 170 s, no error; 411 births,
  65 apoptotic deaths (≈ k_apo × 500 cells × 48 h), host bed under the tumour 0.75 (= exp(−48/168)).
- Ablation switches: k_apo = 0, K_cyc = 0, k_reg = Inf each restore the earlier model exactly (k_apo = 0 draws
  no random numbers).

### 1.3 Final-model baseline and ablations
- **Baseline:** avascular × 5 seeds and vascular × 5 seeds, at 8 mm with every mechanism on (10 runs).
- **Ablations:**
  - Each of the 3 new mechanisms (apoptosis k_apo = 0, O2 cycle K_cyc = 0, co-option k_reg = Inf) is switched off,
    avascular and vascular, 3 seeds each: 18 runs.
  - O2 radius weighting and vessel VEGF uptake are each switched off, vascular only, 3 seeds each: 6 runs.
- **Hypothesis template:** "Switching off X changes [plateau D / plateau end / restart / crash count] by more
  than the seed spread." Each mechanism gets its own direction (for example, no apoptosis gives a larger plateau).

### 1.4 Convergence (E4) on the final model
All at the baseline defaults; avascular unless stated.

| Factor | Levels | Seeds | Runs |
|---|---|---|---|
| dx | 10, 20, 40 µm | 3 | 6 new (20 µm is the baseline) |
| dt_bio | 0.25, 0.5, 1.0 h | 3 | 6 |
| n_mech_iter | 5, 10, 20 | 3 | 6 |
| dx, vascular | 10 µm | 3 | 3 |

- **Pass:**
  - Plateau D within 2 % of the finest level.
  - Plateau end within one 48 h snapshot.
  - The ordering of the γ levels is unchanged (checked in §3).
- **Fail:** the default is refined before any sweep.

### 1.5 Other gate items
- Run 46 (dx 10 µm, old model) was stopped unrecorded on 2026-12-02 at the researcher's request; the dx 10 µm check is done on the final model in E4 instead.
- **Checkpoint key fixed first.** Checkpoints are keyed on the HEAD commit (`experiments/run_snapshot_series.m` line 51), so any commit, even to docs, makes a relaunch miss its checkpoint and start from 0 h (run 46 lost 480 h this way after the 13:29 reboot). Key them on the simulation code (`src/`, `config/`, `experiments/`) instead, the same code the record check protects, with a unit test.
- `tests/run_all_tests.m` passes, with line coverage over `src/` reported.
- Every new file has the CLAUDE.md header, and `CITATION.bib` and `PARAMETER_TABLE.md` are updated.

---

## 2. RQ1 — emergence and size of the plateau

### 2.1 Claims to establish
1. The plateau emerges with no size threshold anywhere in the code (detector without the band).
2. The plateau is a birth–death balance, not a compression or a stall.
3. **The size is predicted, not calibrated:** it follows from the oxygen length and the clearance rate
   through the balance below.

### 2.2 Theory (prediction made before the sweep)
In 2D, a disc of radius R with a viable rim of width w and a necrotic core of radius R − w is
stationary when rim births equal core deaths:

  2πR·w·b ≈ π(R − w)²·d  (thin-rim form; exact annulus area used in the fit)

Here b is births per unit rim area per hour and d is deaths per unit core area per hour (d ∝ 1/τ_clear ∝ k_lys).
With β = b/d this gives

  **R = w·[(1 + β) + √(β(β + 2))]**

- At the current defaults (R ≈ 0.56 mm, w ≈ 0.30 mm), R/w = 1.87 gives β ≈ 0.2.
- Predictions:
  1. w scales with the oxygen length ℓ = √(D_c/k_c), times a factor set by the edge oxygen and c_nec.
  2. β scales as 1/k_lys.
  3. Hence D rises with ℓ and falls as k_lys rises, in a predicted, non-linear way.
- w and β are measured independently, from the cell states and from the birth/death rates, so the prediction is not a fit to D.
- **Correction (2026-12-05, evidence from runs 69–71):** the balance above leaves out apoptosis. At A3's plateau,
  apoptosis removes 5.2 of the 9.3 cells born per hour inside the rim, and only the rest reaches the core. So
  β = (b − k_apo)/(κ·k_lys), not b/d.
  - At R/w ≈ 1.5 the rim is far from thin, so the O2 profile is solved on a disc (Bessel functions), not a slab.
  - `analysis/predict_plateau_size.m` does both, calibrated once on 69–71 (R, w and births per viable cell, from
    `analysis/measure_plateau_balance.m`).
  - Out of sample it predicts A1 (k_apo = 0) at D 1.145 mm against 1.060 measured, and A2 (K_cyc = 0) at 1.099 mm
    against 1.06–1.10 mm before its breakout.
  - The E5 entry of `docs/EXPERIMENT_LOG.md` (2026-12-05) registers the predictions at all 9 points.
  - On the k_lys axis β still scales as 1/k_lys. On the k_c axis it changes much more than b does, because
    b − k_apo is a difference.

### 2.3 Experiments
| ID | Design | Runs |
|---|---|---|
| E5 | k_c ∈ {400, 800, 1600} /h (ℓ = 134, 95, 67 µm) × k_lys ∈ {0.015, 0.03, 0.06} /h, τ_void tied; avascular; 3 seeds | 24 (default point is the baseline) |
| E8a | E_cell ∈ {0.5, 2} kPa (1 kPa is the baseline), avascular, 3 seeds | 6 |
| E5b | k_apo at 3 levels (0, default, 2× default), avascular, 3 seeds | 6 (one level is the baseline) |

### 2.4 Analyses
- For every run:
  - plateau D (band-free, at 0.1, 0.2 and 0.4 µm/h);
  - w (from cell states and from the c_nec depth);
  - b, d and β (corrected birth estimator);
  - anoxic depth.
- Predicted against measured D, with 95 % CIs from the seeds:
  - **Supported** if all 9 E5 points lie within 10 % of the prediction and the residuals show no trend in ℓ or k_lys.
  - **Refuted** otherwise; the failing direction then says which term is missing.
- Plot w/ℓ against the edge oxygen to test the scaling of w with ℓ.
- E8a: D and the plateau end against E_cell. If they move by more than the seed spread, the stress scale enters the size and is reported as a limitation of an assumed parameter.

### 2.5 Validation (published data)
- Anoxic depth against [Grimes2014] (232 ± 22 µm, same D_c).
- Rim thickness and anoxic depth do not depend on dimension; the plateau D does, so it is compared only as a 2D slice.
- Search and verify further data: necrotic-core radius against spheroid radius, ideally from the same spheroid literature. If found, plot the model's (R, R − w) against it.

### 2.6 Report outputs
- Chapter 4:
  - prediction against measurement (one figure);
  - w against ℓ;
  - β against k_lys;
  - the balance over time at the defaults (existing figure, rerun);
  - anoxic depth against [Grimes2014].
- The "calibrated" caveat becomes "calibrated once, then predicted across 9 points".

---

## 3. RQ2 — length and end of the plateau

### 3.1 Claims to establish
1. The plateau ends by a boundary instability (fingering) in every avascular run.
2. The tension–mobility coefficient γ delays the onset, but does not set the size.
3. Onset and dominant mode follow from a linear-stability estimate, organised by Cristini's two groups:
   - G, mitosis relative to tension relaxation;
   - A, apoptosis relative to mitosis.

### 3.2 Theory (E7, derived before the runs)
A boundary mode l on a disc of radius R grows at

  σ_l = a_l − γ·l(l² − 1)/R³

The relaxation term is the one-phase Hele-Shaw rate the code already reproduces
(`test_surface_tension_relaxation.m`). a_l, the drive from the proliferating rim, is measured from the
γ = 0 runs as the early growth rate of each A_l(t).

Starting from the measured noise amplitude ε0, mode l reaches the onset amplitude 0.1 at

  t_onset ≈ t_core + ln(0.1/ε0) / max_l σ_l

where t_core is the time the necrotic core forms.

**Predictions:**
1. t_onset(γ) for the γ > 0 levels, from the γ = 0 data alone.
2. The dominant mode l* = argmax σ_l moves to lower l as γ rises.
3. A stable region σ_l < 0 for every l above a critical γ, which is where the plateau never ends within 1200 h.

In Cristini's terms these are G ∝ R³/(γ·T_cycle) and A = k_apo·T_cycle. Cristini2003 is cited at
abstract level only, because the full text was not read; the exact definitions of G and A must be read
before they are used, otherwise the groups are stated as this model's own.

### 3.3 Experiments
| ID | Design | Runs |
|---|---|---|
| E6 | γ ∈ {0, 3e-5, 1e-4, 3e-4} mm³/h, avascular, 5 seeds | 15 (3e-5 is the baseline) |
| E6b | γ ∈ {1e-4, 3e-4} × k_apo ∈ {0, 2× default}, avascular, 3 seeds | 12 |

The E5 runs (§2.3) also give onsets across k_c and k_lys at no extra cost.

### 3.4 Analyses
- Kaplan–Meier curves of the plateau end per γ, with a log-rank test. Onset time against γ on log axes.
- Mode growth rates:
  - fit ln A_l(t) over the first 48–96 h after the core forms;
  - extract a_l at γ = 0;
  - predict σ_l at the other γ;
  - compare predicted against measured t_onset and l*.
  - **Supported** if the measured onsets lie within the seed spread of the prediction at ≥ 2 of the 3 γ > 0 levels.
- Plateau fate map in the (G, A) plane from E6, E6b and E5: points marked ended or open at 1200 h, with the predicted stability line drawn.

### 3.5 Report outputs
- Chapter 5:
  - D2 replaced by the final-model sweep;
  - Kaplan–Meier figure;
  - predicted against measured onset;
  - the (G, A) fate map.
- The linear-stability section is filled in.

---

## 4. RQ3 — the switch, what follows, and scaling

### 4.1 Claims to establish
1. Angiogenesis ends the plateau before the instability does when the parent vessels lie within a few
   VEGF decay lengths.
2. The switch delay collapses onto one curve in the sprouting drive and the gap.
3. The post-switch regime (stays on the plateau, aborted switch with boom and bust, breakout) has
   boundaries that are lines in the plane of the dimensionless groups.
4. Whether boom and bust survives a lower pruning threshold.

### 4.2 Theory (prediction made before the map)
Steady VEGF decays from the tumour edge over ℓ_V = √(D_v/(λ_v + uptake)) ≈ 0.23 mm (to be recomputed with
vessel uptake). The VEGF at a vessel a gap g away is v_edge·e^(−g/ℓ_V). Below saturation the sprouting
rate per node is p_sprout·v/K_v, so the expected time to the first sprout is

  t_1 ∝ (K_v/p_sprout)·e^(g/ℓ_V) / (v_edge · n_nodes)

To this is added the travel time g/u_tip, with u_tip ∝ χ_tip·|∇v|.

**Prediction:** the switch delay Δt_s, from the start of the plateau to the restart, against
Π_VEGF·e^(−g/ℓ_V) collapses all (g, p_sprout/K_v) points onto one decreasing curve, with a floor set by
the travel time.

**Correction (Claude, 2026-12-07; decided by the researcher the same day: Map A registers the expected sprout rate E as its collapse variable):** near the edge the sprouting rate is saturated,
so the form above holds only beyond about 3ℓ_V.
- Measured on runs 47–51 at 384–432 h, along the line through the centre parallel to the parents: v_edge = 0.112,
  ℓ_V = 0.217 mm, exponential out to 2.9 mm from the edge (scratch analysis `mapA_levels.m`).
- v at the nearest parent node is 0.042 at g = ℓ_V and 0.014 at 2ℓ_V, against K_v = 0.01, so p_sprout·v/(K_v + v)
  is near its ceiling there.
- Proposed collapse variable: the expected sprout rate E(g, p_sprout) = Σ_nodes p_sprout·v/(K_v + v), with v from
  each gap's avascular control at t_ref.
- With K_v fixed, p_sprout = 1.8 × 10⁻⁴, 4.5 × 10⁻⁴, 9.0 × 10⁻⁴ and 1.8 × 10⁻³ /h give 2, 5, 10 and 20 expected
  sprouts per 100 h at g = 2ℓ_V. At 1ℓ_V that becomes 3.1–31, at 4ℓ_V 0.45–4.5 and at 7ℓ_V 0.02–0.24.
- These levels assume the default runs' VEGF. Recompute them from runs 87–89 (distant parents) before launch.

The switch beats the instability when Δt_s < t_onset (from RQ2). This gives a predicted boundary between
staying on the plateau and switching.

### 4.3 Experiments
| ID | Design | Runs |
|---|---|---|
| E9 | wss_crit ∈ {0.1, 0.3, 0.833} Pa at the defaults, vascular, 3 seeds | 6 (0.833 is the baseline) |
| E11 | k_reg ∈ {1/72 h, 1/168 h, Inf} at the defaults, vascular, 3 seeds | 3 (1/168 is the baseline; Inf is the ablation run) |
| Map A | g/ℓ_V ∈ {1, 2, 4, 7} × p_sprout/K_v at 4 levels (spanning 2 to about 20 expected sprouts per 100 h at g = 2ℓ_V), 3 seeds | 48 |
| Map B | σ_collapse ∈ {2, 3.3, 5, 8} kPa × p_sprout/K_v at 4 levels, at the gap where Map A shows switching, 3 seeds | 36 (12 shared with Map A) |
| Map C (only if E9 shows wss_crit changes the regime) | wss_crit at 3 levels × p_sprout/K_v at 4 levels, 3 seeds | 24 |
| E8b | E_cell ∈ {0.5, 2} kPa, vascular, 3 seeds | 6 |

- The gap is set by moving the parent vessels relative to the baseline radius at t_ref = 408 h (R_ref = 1.03 mm; decision 2026-12-04, standing table), so that g is measured from the edge at the reference time. The default model has no plateau edge.
- Each map point needs a matched avascular control. That control is the baseline, or the E9 run at the same gap with p_sprout = 0 (4 control gaps × 3 seeds = 12 extra runs, needed because the vessels' own O2 may change with the gap).

### 4.4 Analyses
- **Regime classification**, `classify_switch_regime.m`, with thresholds fixed before Map A from the baseline and ablation runs, then frozen:
  - stays on the plateau: no perfused sprout inside the tumour and no restart;
  - aborted switch: perfused sprouts reach the tumour, but at least 2 crashes occur, or cell count stays below 2× plateau;
  - breakout: restart, and the cell count stays above 2× the plateau count to the end or until edge contact.
- **Switch delay:**
  - Δt_s against Π_VEGF·e^(−g/ℓ_V) on log axes, with one-parameter fits of the predicted form;
  - collapse quality = residual variance after collapse divided by variance before.
  - **Supported** if the collapse removes ≥ 80 % of the variance.
- **Regime boundaries:**
  - logistic regression of regime against the log groups;
  - the boundary drawn at p = 0.5 with bootstrap bands over seeds;
  - compared with the predicted Δt_s = t_onset line.
- **Post-switch growth (secondary):**
  - fit N(t) ∝ t^α, or a constant radial speed, from the restart to the earlier of 1200 h or edge contact;
  - report α per regime and against the groups;
  - the window is censored by edge contact, so this is reported as exploratory.
- **Boom and bust:**
  - crash count and depth against wss_crit;
  - the boom-and-bust paragraph is written to whichever outcome the data show.
- **Restart robustness:** the 27-setting check (reference time × factor) is repeated on the final model.

### 4.5 Report outputs
- Chapter 6:
  - control and switch (rerun);
  - switch-delay collapse;
  - regime map A and map B with the predicted boundary;
  - E9 and boom-and-bust outcome;
  - growth exponents (exploratory).
- Discussion: contrast with [Owen2009], [Macklin2009], [Welter2008] and [Perfahl2011] (layout dependence).

---

## 5. Run budget and order

| Block | Runs | Approx. cost each | CPU-h |
|---|---|---|---|
| Baseline + ablations (§1.3) | 34 | 4 h | 136 |
| Convergence E4 (§1.4) | 21 | 3 h; dx 10 µm about 12 h | 150 |
| RQ1: E5, E8a, E5b | 36 | 3 h | 108 |
| RQ2: E6, E6b | 27 | 3 h | 81 |
| RQ3: E9, E11, controls, Map A, Map B, E8b | 111 | 5 h | 555 |
| RQ3: Map C (conditional) | 24 | 5 h | 120 |
| **Total** | **≈ 253** | | **≈ 1150 CPU-h ≈ 12 days on 4 cores** |

The costs are estimates from runs 40–46 (2.5 h at 6 mm, about 5 h vascular at 8 mm). The new mechanisms may
add cost, and profiling after run 46 decides whether single-run speed-ups are worth doing (decision B).

**Order:**
1. Gate §1.1–1.2 (code and tests).
2. Baseline and ablations.
3. E4.
4. Gate check.
5. RQ1 and RQ2 sweeps, which are avascular and cheaper, together.
6. E9.
7. Map A.
8. Map B.
9. Map C if needed.
10. Analysis and report chapters in the order of the RQs.

Each block gets one EXPERIMENT_LOG hypothesis before it starts and one takeaway after it.

---

## 6. Open questions (proposed defaults in brackets; say if you want otherwise)
1. k_apo default:
   - [from a verified source; if none, 0.1 × ln2/T_cycle, labelled assumed];
   - the 2× level then tests Holmgren's "balanced by apoptosis" regime.
   **Decided 2026-12-02:** 0.1 × ln2/T_cycle = 2.9e-3 /h, assumed (no verified source).
2. K_cyc for the O2-dependent cycle: [chosen so that cycling halves at c_hyp = 0.25; i.e. K_cyc = c_hyp]. **Decided 2026-12-02:** K_cyc = c_hyp with the cycle scaled to full speed at c_blood (0.625× at c_hyp), §1.2.
3. Host regression rate k_reg: [from Holash1999 or BarthaRieger2006 if a time scale is reported; else 1/(7 days), labelled assumed]. **Decided 2026-12-02:** 1/(7 d), assumed (no time scale in the sources); tested by E11.
4. Avascular runs at 6 mm or 8 mm: [8 mm for everything, one domain for the whole report].
5. Map A sprouting levels: [p_sprout/K_v such that the expected number of sprouts in 100 h at g = 2ℓ_V is 2, 5, 10 and 20].
6. The regime classifier's thresholds: [as in §4.4, frozen before Map A and written into the run hypotheses].
7. Edge contact in vascular runs at 8 mm: [treated as a censored end point, recorded by its error id].
8. Whether Cristini2003's full text can be obtained (library access) to fix the definitions of G and A: [otherwise stated as this model's own groups].
