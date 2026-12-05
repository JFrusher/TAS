# Linear-stability estimate of the fingering onset (E7)

This note derives the growth rate of a boundary mode on the avascular plateau. It
predicts the onset time, the dominant mode and the critical tension, and it says how to test
those predictions against runs. `analysis/fit_mode_growth.m` and
`analysis/predict_edge_instability.m` implement it.

Literature basis: [Greenspan1976] treats the boundary of a growing tumour mode by mode, with
Darcy flow and surface tension. The relaxation term below follows from this model's own
boundary condition, and `tests/science/test_surface_tension_relaxation.m` verifies it
numerically. [Cristini2003] is used only for its qualitative conclusion (the avascular boundary
fingers when relaxation is weak), at abstract level.

## 1. The model's tension term

`src/abm/apply_tissue_flow.m` solves, on each biological step `dt`,

    ∇²P = q            inside the tumour (q = void and lysis sinks)            (1)
    P   = γ dt κ        on the boundary (Laplace–Young)                         (2)
    Δx  = −∇P           cell displacement over the step (Darcy, unit mobility)  (3)

with κ the boundary curvature, smoothed over `curv_smooth`. So the boundary moves with
velocity `V = −γ ∂P̃/∂n`, where P̃ = P/(γ dt) solves (1)–(2) with `P̃ = κ` on the boundary.

## 2. The base state does not depend on γ

On a disc of radius R, κ = 1/R is uniform, so (2) adds the constant γ dt/R to P. A constant
has no gradient, so it moves nothing. The plateau radius and the necrotic core are set by
oxygen, birth, death and lysis alone. This matches the γ sweep in the report: the plateau
diameter changes by under 2 % across a tenfold change in γ (1.10, 1.09 and 1.08 mm).

## 3. Relaxation of one mode

Perturb the boundary to `r = R + δ cos lθ` with δ ≪ R. To first order the curvature is

    κ = 1/R + δ (l² − 1)/R² cos lθ.                                            (4)

The interior harmonic function that matches the perturbation in (2) is

    P̃₁ = δ (l² − 1)/R² (r/R)^l cos lθ,                                         (5)

so the normal velocity at r = R is `−γ l δ (l² − 1)/R³ cos lθ`, and

    dδ/dt |_tension = −γ l (l² − 1) δ / R³.                                     (6)

This is the one-phase Hele-Shaw rate. Its large-l limit is γk³ with k = l/R.

The discrete model does not deliver the full curvature amplitude. Gaussian smoothing over
`curv_smooth` and the grid both damp it. Write `f_l ≤ 1` for the fraction delivered.
At the run settings (dx = 20 µm, `curv_smooth` = 60 µm, R = 0.55 mm),
`tests/science/test_tension_fraction_run_grid.m` measures, at δ = 20 and 40 µm:

| l | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| f_l (δ = 20 µm) | 0.89 | 0.78 | 0.58 | 0.56 | 0.43 | 0.39 | 0.33 | 0.26 | 0.22 | 0.19 | 0.18 | 0.12 |
| f_l (δ = 40 µm) | 1.02 | 0.76 | 0.54 | 0.53 | 0.47 | 0.38 | 0.30 | 0.30 | 0.24 | 0.20 | 0.16 | 0.12 |

The two amplitudes agree to within 0.13 at l = 2 and 0.04 elsewhere, so the response is linear.
The grid damps tension far more than the ideal Gaussian filter alone would: that filter passes
exp(−(l s/R)²/2) ≈ 0.81 at l = 6, against 0.43–0.47 measured. So tension is weak on short
waves. Use the mean of the two rows as f_l.

## 4. Growth rate of a mode

The proliferating rim, apoptosis and lysis together push mode l at some rate a_l. This note
does not derive a_l. It depends on the oxygen-limited rim and on the stochastic birth rule,
and no closed form exists for this model. Instead a_l is measured: in runs with γ = 0,
tension is the only term that changes. Because (6) is linear and the base state is
independent of γ (§2), the two effects add:

    σ_l = a_l − f_l γ l (l² − 1) / R³.                                          (7)

**Stability group.** Define, for each mode,

    G_l = a_l R³ / (f_l γ l (l² − 1)).                                          (8)

Mode l grows if G_l > 1. The plateau is linearly stable if G_l < 1 for every l. The critical
tension is

    γ_crit = max over l with a_l > 0 of  a_l R³ / (f_l l (l² − 1)).             (9)

**Dominant mode.** If the drive grows linearly with l, a_l = c·l (an assumption the γ = 0 fit tests), and
f_l ≈ 1, then
dσ_l/dl = 0 gives

    l*² = (c R³/γ + 1)/3,     γ_crit = c R³/3 (from l = 2).                    (10)

So the fastest mode moves to lower l as γ rises: in this model, tension should give fewer, wider fingers.
Equation (10) holds only for f_l ≈ 1, and the measured f_l (§3) fall well below 1 for l ≥ 4.
The effective relaxation f_l·l(l² − 1) then grows roughly as l² rather than l³ (5.7, 18.5, 94 and
262 at l = 2, 3, 6 and 13), so the run grid favours shorter waves than (10) predicts. Use (7)
with the measured f_l for every prediction; (10) only shows the trend.

**Scale.** At the default γ = 3×10⁻⁵ mm³/h and R = 0.55 mm, tension relaxes mode 6 at
f_6·γ·6·35/R³ = 0.45 × 0.038 = 0.017 /h, a time of about 59 h. Mode 3 relaxes at
0.77 × 0.0043 = 0.0033 /h (about 300 h). The
cell-cycle rate ln 2/T_cycle is 0.029 /h. Tension can therefore compete with growth for the
modes the edge metric sees (l ≤ 12). That is consistent with the plateau length depending
strongly on γ.

## 5. Onset time

The core forms at t_core. If each mode starts the plateau at amplitude ε0_l (relative to R) and then grows at σ_l,
the boundary has visibly fingered when some mode reaches A_on = 0.1:

    t_onset = t_core + min over l with σ_l > 0 of  ln(A_on/ε0_l)/σ_l.            (11)

If no mode grows, t_onset = ∞ and the plateau is linearly stable. Under (11), the delay
after t_core scales as 1/σ_l*. Increasing γ lowers σ_l* until it reaches zero at γ_crit, so the
delay should diverge as γ → γ_crit. That fits the open plateaus seen at the largest γ in the
earlier sweep.

## 6. Test procedure

The test uses the γ sweep rerun on the final model, with γ ∈ {0, 3×10⁻⁵, 10⁻⁴, 3×10⁻⁴} and
five seeds each. The runs already record `edge_modes`: the 12 relative amplitudes from
`src/metrics/compute_edge_modes.m` at each history sample. Row l = 1 is a translation and is
dropped.

1. **Fit the drive.** For each γ = 0 run, fit ln A_l(t) on [t_core, t_core + 96 h] by least squares
   (`fit_mode_growth`). This gives a_l and ε0_l. Average over seeds.
2. **f_l.** Measured in §3 at R = 0.55 mm. Measure again if the baseline's plateau radius
   differs by more than about 10 %.
3. **Predict.** For each γ > 0, apply (7)–(11) (`predict_edge_instability`) with the γ = 0
   a_l and ε0_l. This predicts t_onset, l* and γ_crit without using the γ > 0 runs.
4. **Compare.** Compare the prediction with the measured onsets and with the dominant mode at
   onset (`l_dom`). The prediction holds if the predicted onset falls within the seed spread
   at each γ, and the predicted ordering of l* with γ is seen.

**Assumptions** (each one can fail and be seen to fail):

- the amplitudes stay linear (A ≪ 1) over the fit window;
- R stays constant over the onset (plateau);
- a_l is independent of γ, which holds only if the base state is (§2);
- the mode amplitudes from the 95th-percentile edge track the true boundary.

If step 4 fails while step 1 fits well, the likely cause is the third assumption: tension
also changes the rim, through cell rearrangement, which (7) leaves out.
