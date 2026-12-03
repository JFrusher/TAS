# Why the avascular baseline has no plateau: co-option delays the necrotic core

The avascular runs of the 8 mm baseline (runs 47–51, `docs/EXPERIMENT_LOG.md` 2026-12-02) have no dormant window on
any seed. This note explains why, from the model's own equations, and lists the runs that would test the account.
Every number in §3 and §5 is printed by `analysis/evidence_cooption_dormancy.m` from the recorded runs.

Literature basis: [Holash1999] describe tumours that first co-opt host vessels and then lose them to regression,
which is the mechanism `src/vasculature/update_host_bed.m` adds. The equations below are not from the literature.
They follow from this model's O2 source and uptake terms (`src/pde/step_oxygen_pde.m`) and its bed decay rule.

## 1. What changed

Before the baseline, the host capillary bed under the tumour was removed at once (k_reg = Inf). The tumour then
drew O2 only from the bed outside its edge and from the two parent vessels, so a necrotic core formed once the tumour
was a few O2 penetration lengths across. Rim growth and core loss balanced at D ≈ 1.1 mm (runs 35–42).

The baseline lets the tumour co-opt the bed: covered bed decays as h = exp(−k_reg t), with 1/k_reg = 168 h, so the
tissue under the tumour keeps an O2 supply for a while.

## 2. The account

**Local balance.** Deep inside the tumour, more than a few ℓ_O2 ≈ 0.08 mm from its edge and from the parents,
diffusion is too short-ranged to matter. Supply then equals uptake at each point:

    P h (1 − c) = (k φ_v + λ h) c,   so   c = P h / (k φ_v + (P + λ) h)                    (1)

with P = P_host = 500 /h, λ = λ_c_host = 100 /h, k = k_uptake_c = 800 /h, φ_v the viable cell area fraction
(averaged over ~ℓ_O2) and c as a fraction of c_blood. `analysis/predict_interior_oxygen.m` evaluates (1).

**Necrosis threshold.** Cells turn anoxic where c < c_nec = 0.05. Setting c = c_nec in (1):

    h* = c_nec k φ_v / (P (1 − c_nec) − c_nec λ)                                          (2)

**Core onset.** Bed covered since t = 0, at the centre, reaches h* at

    t* = ln(1/h*) / k_reg                                                                  (3)

(`analysis/predict_core_onset.m`). With the measured φ_v = 1.22–1.23, h* = 0.104–0.105 and t* = 379–380 h.

**Necrotic front.** The bed at radius r began to decay when the edge passed r. So r turns anoxic t* after the edge
reached it, and the front follows the edge's past position:

    R_nec(t) = R(t − t*)                                                                   (4)

The front therefore moves at the edge speed of t* earlier, when the tumour grew fast. The current edge is slow, so
the front catches up with it and the viable shell thins.

**Breakup.** Once the shell is gone, cells survive only where another O2 source is near: the two parent vessels,
1.0 mm either side of the centre. The tumour splits into two lobes on the parents, an l = 2 shape set by the parent
geometry rather than by a boundary instability.

## 3. Evidence (runs 47–51, seeds 1–5)

| Test | Prediction | Measured (range over seeds) |
|---|---|---|
| (1) in the deep interior, 288 h | c = c_pred | (c − c_pred)/c median +0.067 to +0.071, IQR within [+0.052, +0.090] |
| (1) in the deep interior, 384 h | c = c_pred | median +0.071 to +0.075, IQR within [+0.057, +0.092] |
| (3) core onset | 379–380 h | first N_anoxic > 50 at 396–420 h, D 2.01–2.11 mm |
| (4) R_nec at 432 / 480 / 528 h, t* = observed onset | R(t − t*) | R_nec below R(t − t*) by 0.00–0.07 mm |
| (4) front speed, 432–528 h | 2.5 µm/h | 2.1–2.6 µm/h; current edge 0.5–0.6 µm/h |
| breakup mode | l = 2 | first A_l > 0.1 at 540–564 h: l = 2 on 4 seeds, l = 4 on seed 5 (l = 2 from 624 h); A_2 reaches 0.30–0.35 by 720 h, odd modes ≤ 0.11 |
| breakup axis | along the line joining the parents (x) | long axis of the tumour within 3.8° of x on all 5 seeds at 576–720 h (7.0° at 960 h); elongation 0.50–0.61 at 624–720 h, against 0.01–0.04 at 432 h |
| live cells after the core forms | — | peak 13 900–14 600 at 492–516 h, then −31 to −35 % by 600–624 h |
| survivors on the parents, 672 h | rim near the parents | 75–82 % of proliferating cells within 0.4 mm of a parent, against 54–57 % of tumour area; median O2 0.26–0.28 within 0.2 mm of a parent, 0.09–0.12 beyond 0.6 mm |

Reading the table:

- **(1) holds to 7 %.** Diffusion from the better-supplied edge lifts the interior O2 a little above the local
  balance, so (1) is slightly low. The bias is the same at 288 h and 384 h and on every seed.
- **(3) is early by 16–40 h (4–10 %).** Two known biases point the same way. The 7 % bias of (1) delays the true
  onset by about 12 h. The observable needs 50 anoxic cells and is sampled every 12 h, so it lags the first one.
- **(4) holds once the observed onset is used.** With the predicted t* = 380 h the front lags R(t − t*) by about
  0.1 mm; that lag is the onset bias above. With each seed's observed onset, the residual 0.00–0.07 mm is within
  the 0.05 mm shell width of the front estimate plus 12 h of front motion (0.03 mm).
- **Breakup.** l = 2 dominates and the surviving proliferating cells sit near the parents, where O2 is 2–3 times
  the interior level. The tumour is round at 432 h and then stretches along the line joining the parents on every
  seed; a filled ellipse with elongation 0.6 is twice as long as it is wide. In an isotropic setting a boundary
  instability would pick its axis at random from seed to seed, and the square grid could favour x or y but not x
  over y. Axis and elongation come from the second moments of the enclosed mask
  (`analysis/compute_principal_axis.m`). By 1200 h the tumour is nearly round again (elongation 0.04–0.13).

## 4. Why there is no plateau

At t* the tumour has D ≈ 2.0 mm, the top of the 1–2 mm dormancy band, and its edge has just reached the parents
(R = 1.0 mm at 384–396 h). Before t* the interior is oxygenated, so the tumour grows straight through the size at
which the k_reg = Inf model stalled (D = 1.1 mm, reached at 180 h here).

After t* growth slows but does not stop. Between 432 and 528 h the edge moves at 0.5–0.6 µm/h, three times the
dormancy limit of 0.2 µm/h, at D 2.1–2.25 mm, above the band. Live cells peak at 13 900–14 600 (492–516 h) and
then fall by 31–35 % to a minimum at 600–624 h, as the front reaches the edge; D there is 1.92–1.97 mm.
The two lobes on the parents then grow along them (§5), and D reaches 2.47–2.58 mm by 768 h. No 200 h stretch meets
both the band and the rate limit.

## 5. Open question: what sets the plateau once the core forms?

The account says when the core forms; it does not say whether the tumour then stops. Three conjectures, each using
the measured R(t) and h* from §3:

- **A. The core must form before the edge reaches the parents:** R(t*) < g, with g = 1.0 mm the distance from the
  centre to a parent. R reaches g at 384–396 h, so A needs 1/k_reg < 170–175 h. The default, 168 h, is on the edge.
- **B. The core must form before the tumour outgrows its k_reg = Inf plateau:** R(t*) < R_p. With R_p = 0.56 mm
  (runs 40–42, earlier mechanisms), reached at 180 h, B needs 1/k_reg < 80 h. R_p of the current model is unknown
  until the k_reg = Inf ablation runs.

- **Ring: no finite k_reg gives a plateau.** The outer edge always sits on freshly covered bed, so the tumour could
  keep growing as a ring whose core dies t* behind its edge.

**After the breakup** (runs 47–51; seed 1 in `results/runs/20261203T091509Z_ce967e80/figures/spatial_snapshots.png`)
the tumour is two lobes, each centred on a parent, around an emptying centre. Each lobe has a proliferating rim and a
line of proliferating cells along its parent. From 576 to 960 h:

- **along the parents** the lobes lengthen: the half-height of the tumour within 0.3 mm of a parent grows from
  0.61–0.70 to 1.43–1.57 mm (2.1–2.4 µm/h per end), and reaches 2.13–2.32 mm at 1200 h;
- **midway between the parents** the tumour does not grow: the half-height within 0.3 mm of the midline changes by
  −0.06 to +0.14 mm (0.92–1.15 mm at 960 h); later the ends of the lobes widen into this strip;
- **across the parents** the lobes reach about 0.9–1.0 mm beyond each parent (x-extent 3.78–4.00 mm at 960 h) and
  stop: 3.80–3.88 mm at 1200 h on 4 of 5 seeds (4.44 mm on seed 3).

The flanks stop although most live cells more than 0.6 mm from a parent stand on fresh bed: 73–79 % of them sit on
bed above h* at 960 h (77–87 % at 1200 h). So once its edge has reached the parents, the tumour grows only along
them, and they run the length of the domain. This is what A assumes, and it counts against the ring: fresh bed under
an edge does not keep it moving. It does not separate A from B.

The runs in §6 test Eq. 3 and the role of the delay. A run with the parents 2 mm from the centre (drafted as runs
87–89 in `docs/EXPERIMENT_LOG.md`) would separate A from the ring: the core forms at R ≈ 1.0 mm (Eq. 3), before the edge reaches the parents. If growth after the core
needs the parents (A), the edge then stops everywhere, as the midline and the flanks do here, near D ≈ 2 mm; if
fresh bed is enough (the ring), it keeps growing.

## 6. Predictions, and the runs that test them

| Run | Prediction | What it tests |
|---|---|---|
| k_reg = Inf (ablation A3) | the core forms by diffusion limitation, well before 396 h, and a plateau returns | whether the delay is what removes the plateau; also measures R_p of the current model |
| k_reg = 1/48 h | core onset at t* = 108–109 h (Eq. 3); a plateau if and only if the k_reg = Inf runs have one | Eq. 3 at another k_reg; a short delay acts like none |
| k_reg = 1/336 h | core onset at t* = 758–761 h (Eq. 3); no plateau | Eq. 3 at another k_reg |

The onset times use φ_v = 1.22–1.23 from the baseline; each run's own φ_v at its onset gives its own t*. The baseline
onsets lie 4–11 % after t*, and the history is sampled every 12 h, so an onset within 15 % of t* plus 12 h agrees
with Eq. 3.

## 7. Limits

- (1) ignores the parents and sprouts, so it is used only more than 0.3 mm from a parent and only in avascular runs.
- The front estimate uses shells around the cell centroid, which is valid only while the tumour is round
  (to about 528 h, before the breakup).
- The account explains why the core is late. It does not give R_p, the rim–core balance of the current model,
  which still has no closed form (E5).
