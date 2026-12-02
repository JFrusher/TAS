# Report review and rewrite plan

Status: review of `report/` at commit c1c8dca (2026-12-02), written as an examiner in mathematical
oncology would read it. Every claim below points at the text or code that shows it. Literature marked
*(verify)* is **not** in `CITATION.bib`; check each source yourself before citing it.

## Verdict

The engineering is excellent: verified solvers, bitwise reproducibility, a record for every run. The
science is not yet a thesis. The headline result ("dormancy emerges without a size threshold") is
measured with a detector that has the 1–2 mm band built in, from parameters tuned until that detector
passed. Half the results come from earlier model versions. The angiogenesis results rest on a pruning
threshold that no sprout in this geometry can reach and on an oxygen source that is about to change. RQ3,
the abstract and the conclusions are empty. The text reads as a lab notebook (run letters, decision
numbers, "a researcher decision made after the runs") rather than an argument. It needs a rewrite
around one final model version and a smaller set of claims that the evidence can carry.

## Major problems

### M1. The dormancy claim is circular
- The window detector only accepts diameters inside the 1–2 mm band:
  `src/metrics/compute_dormant_window.m:35` with `params.gate.D_band_mm = [1 2]` (`config/default_params.m:114`).
  A plateau at 0.8 or 2.5 mm would score "no window", so "dormant at 1–2 mm" can only come out true or
  absent; it can never come out false at another size.
- The parameters that set the plateau were chosen so that the check passes. `k_lys` is
  "[Assumed — calibrated] … tuned so that Gate 1 (1–2 mm avascular plateau) holds"
  (`docs/PARAMETER_TABLE.md:5,80`). γ's default is "the smallest tested value that gives a dormant window
  of at least 200 h" (Methods, tissue flow). `k_c`, `P_c`, `P_H` and `λ_H`, which set the oxygen
  length and hence the plateau size, are all "assumed" (Appendix A).
- RQ1 ("emerges without a hard-coded size threshold") is therefore not answered. The model has no
  threshold, but the measurement does, and the calibration targets it.

**Needed:**
- a threshold-free plateau measure (growth rate only, any size);
- the plateau size explained mechanistically: D against ℓ = √(D_c/k_c), k_lys and T_cycle from a small
  sweep, set against a Greenspan-type balance (rim thickness × proliferation = core lysis);
- k_lys stated honestly as calibrated to the 1–2 mm target, with the prediction separated from the
  calibration.

### M2. Results come from different model versions
- The γ sweep (RQ2's main evidence, D2) used the instant void sink. The baseline (D9) uses the
  rate-limited sink. The angiogenesis runs use moved parent vessels.
- Run Q, run 28 and D1/D5/D6/D7 are earlier models.
- An examiner will ask which model the thesis is about. Every result in the main chapters must come
  from one final model; the development history goes in an appendix.
- The γ claim needs rerunning on the final model: 3 levels × 3 seeds, plus γ = 0.

### M3. The dormancy outcome depends on arbitrary measurement choices that are never tested
- Window length is the dependent variable of RQ2. It depends on |dR/dt| < 0.2 µm/h, on the band, on
  the 12 h sampling and on the closing radius of the mask. None of these is varied.
- 0.2 µm/h over 260 h is 52 µm of growth, about 5 % of the radius.
- R_eff jumps when bays seal (the report admits this in Limitations), yet R_eff is the primary measure.

**Needed:** window length against the rate threshold (0.1, 0.2, 0.4 µm/h), the same statistic from
cell count, and a sentence on which conclusions survive. This is analysis only, with no new runs.

### M4. "Dormancy" is a transient plateau, and its ending may be an artefact
- Biological dormancy (Folkman; Holmgren et al. 1995 *(verify)*) is a long steady state of balanced
  proliferation and death. Here the plateau lasts about 11 days and ends by a boundary instability
  (fingering) without any vessels.
- The fingering is the known behaviour of 2D free-boundary tumours under low surface tension (Cristini,
  Lowengrub & Nie 2003 *(verify)*; Byrne & Chaplain 1996 *(verify)*). Without that framing, an examiner
  will say the "end of dormancy" is a 2D surface-tension artefact, not biology.
- Greenspan1976 is cited for stability but never used quantitatively.

**Needed:**
- Call it a quasi-steady plateau.
- Compare the onset time and the dominant mode with the linear stability prediction for the measured
  γ, R and growth rate (an analytical result already half-built in the surface-tension science test).
- Present γ as a *capillary number* that controls plateau stability. That is a sharper and more
  defensible contribution than "surface tension sets the length of dormancy".

### M5. The mechanical thresholds are compared with an assumed stress scale
- Cell stress is summed overlap strain × E_cell = 1 kPa, which is "[Assumed]"
  (`config/default_params.m:76`). It is compared with σ_arrest = 6 kPa (Helmlinger1997, measured) and
  σ_collapse = 3.3 kPa (from Stylianopoulos2012, measured).
- A measured threshold compared with an assumed read-out is not a measurement. Π_σ = σ_arrest/σ_collapse
  ≈ 1.8 is presented as a physical group, but it depends on E_cell only through the stress read-out.
- `n_mech_iter = 10` (assumed) also sets how much overlap, and hence stress, survives each step.

**Needed:** sensitivity of the stress distribution and of collapse to E_cell and n_mech_iter, or define
the thresholds in units of the model's own stress scale and say so.

### M6. No time-step or mechanics convergence
- There is no science test or run that varies dt_bio (`tests/science/` has none).
- T_nec = 6 h is 12 steps. Necrosis waves, the 84 h crash lag and the mechanics relaxation all depend
  on the step.
- The grid study is a single fine run (run 39) whose window is 22 % shorter, below the coarse 95 % CI.
  The text calls this "unchanged". dx = 20 µm is one cell diameter, so this is not a convergence study in
  the usual sense.

**Needed:**
- dt_bio ∈ {0.25, 0.5, 1.0} h, 3 seeds (about 9 runs, ~25 CPU-h);
- n_mech_iter ∈ {5, 10, 20} on one seed;
- a third grid level or an honest statement that the diameter converges and the window does not.

### M7. The boom and bust is a parameter mismatch, reported as a finding
- The text shows that no flowing sprout ever reaches wss_crit = 0.833 Pa (largest 0.34 Pa), so every
  sprout bridge is pruned after T_prune = 66.7 h by construction.
- Both values come from Owen2009 Table 3, for a different geometry and pressure drop. The 11 crashes
  are therefore a consequence of applying Owen's pruning rule outside its calibration, plus all-or-nothing
  oxygen release.
- The text half-admits this ("reported as behaviour of the model"), but the Introduction lists it as a
  contribution, and the Discussion compares it with Owen's "stagnation and sudden expansion" as if it
  were corroboration.
- The planned radius weighting of oxygen release (PHASE3_PLAN) will change D12 and D13 anyway.

**Needed:**
- Rerun after the oxygen fix.
- Sweep wss_crit (or T_prune) down to where some sprouts survive, to show whether boom and bust is
  generic or a threshold effect.
- Make the contribution the *conditional* statement: "with shear-based pruning calibrated as in Owen
  2009, sprout bridges in a 2D network carry too little shear to survive, which produces …".

### M8. The angiogenesis result is near-trivial as stated, and its interesting part is hidden
- "Adding perfused vessels restarts growth earlier than not adding them" is expected.
- The interesting physics is in a design note: the parent vessels had to be moved from 0.8/5.2 to
  2.0/4.0 mm because "the VEGF gradient never reached them" (decay length 0.23 mm). Whether the switch
  happens is then set by the distance to the nearest vessel relative to the VEGF decay length.
- That is a testable, threshold-like result (switch iff gap ≲ n·ℓ_VEGF), and it is the natural RQ3
  axis. It is currently a footnote.
- The restart measure (1.5× the count at 288 h) was chosen after seeing the runs. That needs a
  sensitivity check (1.25×, 2×, reference 240/336 h), or an examiner will call it post hoc.

### M9. RQ3, the abstract and the conclusions are empty
- The regime map is the most PhD-like part, and it has no data.
- The planned map (2 axes × 4 levels × 3 seeds) varies p_sprout/K_v and σ_collapse. It does not vary
  Da_O2, and it leaves out γ, the one parameter with a proven strong effect.
- A "scaling collapse" over 4 levels of 2 axes cannot establish a scaling law.

**Needed:** either reduce RQ3 to "regime map of the switch over vessel distance and angiogenic drive",
or keep the scaling ambition and budget the runs. Π_σ also needs M5 fixed before it means anything.

### M10. The literature review cannot support the novelty claim
- 20 references. The claim "each of these studies isolates part of the problem" is false as written:
  Owen2009 itself couples cells, a sprouting network, flow, collapse and pruning.
- Missing, at minimum *(verify each)*:
  - avascular limit and spheroids: Thomlinson & Gray 1955; Sutherland 1988;
  - switch biology: Hanahan & Folkman 1996; Holmgren et al. 1995 (dormancy by balanced proliferation
    and death); Naumov et al. 2006;
  - instability and surface tension: Byrne & Chaplain 1996; Cristini, Lowengrub & Nie 2003;
  - coupled vascular tumour models: Macklin et al. 2009; Shirinifard et al. 2009; Bartha & Rieger 2006
    and later Welter & Rieger (vessel co-option, collapse, regression); Perfahl et al. 2011;
  - reviews of hybrid and multiscale models of tumour growth.
- The real gap must be stated narrowly: probably "how tissue surface tension and necrotic volume loss
  together control the duration and ending of the avascular plateau, and how vessel proximity gates the
  switch, in a hybrid model with an incompressible tissue flow".

### M11. No validation
- Only verification is reported. No quantity is compared with experiment.
- Cheap comparisons that are possible now:
  - viable rim thickness and necrotic fraction against spheroid data;
  - growth curve shape before the plateau (Gompertzian or not);
  - the hypoxic depth against Thomlinson & Gray's ~150 µm *(verify)*.
- 2D-to-3D needs an explicit conversion (Limitations says this, but the headline still compares 1.1 mm
  directly with Folkman's 1–2 mm).

### M12. The writing is a notebook, not an argument
- Run letters (Q, V, P…), decision numbers (D1–D13), `\repofile` paths and "researcher decision" appear
  mid-sentence throughout. Move provenance to captions, a footnote or Appendix C.
- Methods contains Results: the void-rule development with Figs D7/D8 and the detached-cell evidence
  (D3). Methods should describe the final model only.
- Paragraphs are strings of numbers with little interpretation, and no figure shows the *mechanism* of
  dormancy. The Greenspan balance is asserted, never shown: there is no rim-thickness, proliferation-rate
  or lysis-rate time series.
- "Surface tension" for γ (units mm³/h) is tension × mobility. Name it a tension-mobility coefficient,
  or work with the capillary number.
- WSS is reported in both Pa and dyn/cm² in one paragraph; use one unit.
- Cells "up to 3 mm from the centroid, outside the closed tumour mass" (kymograph) are unexplained.
  An examiner will ask whether shed cells move by mechanics alone with no tissue resistance (an
  artefact of the detached-cell rule).
- Statistics: n = 3, t-intervals assuming normality, and an ANOVA with right-censored values. Use
  more seeds (5+) for headline numbers and a censoring-aware comparison (e.g. Kaplan–Meier with a
  log-rank test), or report ranges without inferential claims.
- The title says "Avascular Tumour Growth", but half the thesis is vascular.

## Smaller points
- The test coverage figure (100 %, 411 lines) is for the avascular code only. Either update it or drop
  it; coverage is not a scientific result and belongs in Appendix B only.
- The determinism test is 40 steps with 66 cells. Say so, and cite the full-run replays (runs 44/45
  bitwise) as the stronger evidence.
- "VEGF dimensionless" and K_v = 1e-2 have no physical calibration (Owen's V_sprout is in other units;
  `PARAMETER_TABLE.md:65`). Then Π_VEGF has no physical meaning beyond the model. Say so.
- The host bed supplies oxygen everywhere outside the tumour (a capillary bed perpendicular to the
  plane). This is the actual oxygen source that sets the plateau, but the Introduction speaks of
  "surrounding vessels". Make it explicit in the Assumptions.
- Appendix D duplicates Methods equations in discrete form. That is fine, but cross-reference it once,
  not in every paragraph.

## Rewrite plan

### Target structure (one final model, claims sized to evidence)
1. **Introduction:** biology of the avascular limit and the switch; models (expanded review, M10); a
   narrow gap; 3 research questions restated (below); contributions.
2. **Model:** final model only; Assumptions first; no development history, no run labels.
3. **Numerics and verification:** solvers, guards, convergence in dx, dt and n_mech_iter (M6),
   analytical tests, reproducibility in one paragraph.
4. **The avascular plateau** (RQ1):
   - the plateau measured threshold-free (M1, M3);
   - its size explained by the oxygen length and lysis balance, with a figure of the rim budget over
     time;
   - validation against spheroid data (M11).
5. **Stability and the end of the plateau** (RQ2): γ as a capillary number; window and onset against γ
   on the final model; onset and mode compared with linear stability (M4).
6. **The angiogenic switch** (RQ3): the switch gated by vessel distance / ℓ_VEGF and angiogenic drive
   (M8); a sensitivity of the restart measure; boom and bust presented as conditional on the pruning
   calibration, with the wss_crit sweep (M7); the regime map over those axes (M9).
7. **Discussion:** findings against literature; limitations tied to assumptions; future work.
- **Appendices:** parameters (calibrated, assumed and sweep shown separately); model development
  history (void rule, detached cells, vessel move, D1–D13 with run IDs); verification tests; code and
  equations; reproducibility.

### Proposed research questions
- **RQ1.** Does a quasi-steady plateau emerge, and what sets its size?
- **RQ2.** What sets how long the plateau lasts and how it ends?
- **RQ3.** Under which conditions (vessel distance, angiogenic drive, vessel compliance) does
  angiogenesis end the plateau, and what growth follows?

### New evidence needed (in order of value per CPU-hour)

| # | What | Cost | Fixes |
|---|------|------|-------|
| E1 | Threshold-free plateau metric; window sensitivity to rate threshold, band and size measure | analysis only | M1, M3 |
| E2 | Rim/proliferation/lysis budget over time from existing runs (check that the history holds division and lysis counts; else one instrumented rerun) | analysis / 1 run | M1, M12 |
| E3 | Restart-measure sensitivity (factor, reference time) | analysis only | M8 |
| E4 | dt_bio and n_mech_iter convergence | ~12 runs | M6 |
| E5 | Plateau size against ℓ (k_c) and k_lys, 3 × 3 levels × 2 seeds | ~18 runs | M1 |
| E6 | γ sweep rerun on the final model, 4 levels (including 0) × 5 seeds | ~20 runs | M2, M4 |
| E7 | Linear stability prediction of onset and mode against E6 | analysis + derivation | M4 |
| E8 | E_cell sensitivity of stress and collapse | ~6 runs | M5 |
| E9 | Oxygen radius weighting (planned), then wss_crit sweep, 4 levels × 3 seeds | ~15 runs | M7 |
| E10 | Regime map over vessel gap/ℓ_VEGF × p_sprout/K_v (× σ_collapse if M5 is resolved) | 48+ runs | M8, M9 |
| E11 | Validation numbers from spheroid literature (rim thickness, necrotic fraction) | reading | M11 |

E1–E3 and E7 need no simulation and can start now, while run 46 finishes.

### Writing rules for the rewrite
- Each section opens with the question and closes with the answer in one sentence.
- No run letters or decision numbers in running text. Provenance goes in figure captions ("3 seeds")
  and Appendix C.
- Every number either feeds a conclusion or goes to an appendix.
- Separate what was calibrated from what is predicted, every time a plateau size is quoted.
- One unit per quantity (Pa for stress and WSS; µm or mm consistently).
- Claims about the boom and bust are always conditional on the pruning calibration.

### Decisions for the researcher
1. Narrow the thesis to the three RQs above, with the angiogenesis axis changed to vessel distance /
   ℓ_VEGF? Or keep the original RQ3 (dimensionless scaling laws) and budget for it?
2. Rerun the γ sweep on the final model (E6) so that RQ2 rests on one model version?
3. Accept k_lys as calibrated and present the plateau size as a consistency check rather than a
   prediction, or run E5 to make it a prediction?
4. Change the title to drop "Avascular" (or restrict the thesis to avascular growth)?
5. Literature: will you supply or approve the *(verify)* sources, so they can go into `CITATION.bib`?

## Status (2026-12-02)

Researcher decisions: keep the RQ3 scaling ambition and budget the runs; rerun the γ sweep on the final
model (E6); run E5 (k_c × k_lys) so the plateau size scales as a prediction; title without "Avascular";
verified literature added (14 keys in CITATION.bib).

| Item | Status |
|---|---|
| M1 circular claim | Size band shown to do no work (identical plateaus without it); k_lys and γ stated as calibrated in text and Appendix A. E5 pending. |
| M2 mixed versions | Old-model results moved to Appendix B or flagged (γ sweep). E6 pending. |
| M3 thresholds | Plateau at 0.1/0.2/0.4 µm/h reported; diameter, end and γ ordering robust, length not. |
| M4 dormancy | Renamed plateau throughout; transient, ends by fingering (Cristini2003). |
| M5 stress scale | Assumption `ass:stress` and a limitation; E8 pending. |
| M6 convergence | Convergence section states what is and is not shown; E4 pending (run 46 is the dx 10 µm level). |
| M7 boom and bust | Written as conditional on the pruning threshold, WSS in Pa; E9 pending. |
| M8 restart | 27/27 settings positive (96–576 h); distance gate in units of ℓ_VEGF. |
| M9 RQ3 | Regime map design kept with TODOs; E10 pending. |
| M10 literature | Introduction and Discussion rewritten with the added keys. |
| M11 validation | Oxygen depth vs Grimes2014 (293 vs 232 ± 22 µm); birth–death balance vs FolkmanHochberg1973/Holmgren1995. |
| M12 writing | Run letters, \decision and \repofile removed from the main text; provenance in captions and Appendix E. |
| E7 linear stability | Section and TODO in place; derivation pending. |
