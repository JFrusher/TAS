# EXPERIMENT_LOG.md — human research logbook

One entry per experiment, newest first. Machine provenance (commit, dirty flag, param hash, seed, metrics) lives in `results/run_log.csv` and in each `results/runs/<run_id>/run_manifest.json`. This file records the *why* and the *takeaway*.

## Template

```markdown
### YYYY-MM-DD — <short title>
- **run_id / git_commit:** <run_id> / <short hash> (dirty: yes/no)
- **Hypothesis:** <what you expect and why, with the mechanism>
- **Change vs. previous run:** <params changed (old → new) and/or code changed (file, reason)>
- **Evidence:** <the numbers that test the hypothesis: metrics, profiles, figure paths>
- **Takeaway:** <supported / refuted / unclear, and the next step>
```

## Entries

### 2026-11-30 — Gate 1 plateau debugging (avascular baseline, p_sprout = 0)
- **run_id / git_commit:** pre-logbook probe runs / 2fda540 → c0be156
- **Hypothesis:** an O2-limited spheroid with necrotic lysis plateaus at D ≈ 1–2 mm (Greenspan balance predicts D ≈ 1.44 mm with k_lys = 0.03 /h).
- **Change vs. previous run:** (A) area-fraction host occlusion → (B) binary per-step occlusion → (C) persistent `host_bed` [Holash1999] → (D) Greenspan inward drift after lysis.
- **Evidence:**
  - A: D = 5.39 mm at 1200 h; core c = 0.08 > c_nec; 18 % of host O2 supply entered the core.
  - B: D = 4.07 mm; 20 % of core grid cells empty; O2 rose toward the centre (0.23 vs 0.065 at the rim).
  - C: hollow ring, cells only at r = 1.38–2.25 mm; empty core at c = 0.053.
- **Takeaway:** each run exposed a missing mechanism, not a tuning problem. Run D is pending.
