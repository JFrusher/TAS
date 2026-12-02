# Performance plan: using all 4 cores

Status: **decisions made 2026-12-02 (see the end). No code written yet.** Speed figures marked *unmeasured*
are expectations from the code structure; step P0 measures them before anything is built.

## Where the time goes (evidence so far)

- Run 46 relaunch, alone on the 4-core container: the Octave main thread at **98 %**, the 3 OpenBLAS worker
  threads at **~31 % each**, about 190 % in total. Nothing caps it (CPU affinity 0-3, no thread limits set).
  The run is limited by one core.
- One step (`src/engine/step_simulation.m`, dt_bio = 0.5 h, 2 400 steps to 1 200 h) does:
  - two sparse direct solves on the grid (`step_oxygen_pde`, `step_vegf_pde`: `A \ b`, matrix rebuilt every
    step; 90 000 unknowns at dx 20 µm, 360 000 at dx 10 µm);
  - 11 neighbour searches over all cells (`compute_solid_stress`: `n_mech_iter` = 10, plus the stress pass);
  - a small vessel-network flow solve (`solve_vessel_flow`), plus several `accumarray` projections to the grid.
- Octave runs `parfor` serially. Inside one run, only BLAS / LAPACK / sparse-solver calls use extra cores,
  which is why the workers sit at ~31 %.
- **Not yet known:** the share of each step taken by the solves, the mechanics and the vessels, and how the
  share grows with cell count. The Krogh instrumentation (`krogh_instr.m`, queued for after run 46) profiles
  Gate 1 at 48 h and 240 h and answers this.

## Candidates

### A. Run independent simulations in parallel, one per core (the multi-core win)

Seeds and sweep points are independent, so 4 Octave processes can run at once, each pinned to one BLAS thread
(`OPENBLAS_NUM_THREADS=1`).

- **Gain** (*unmeasured*): throughput about 2.5-3.5x over running them one after another. Each run loses its
  ~0.9 core of BLAS help, so it gets somewhat slower, but four run together.
- **Phase 3 sweep:** 48 runs (4 p_sprout/K_v levels × 4 σ_collapse × 3 seeds). Total time is
  per-run time × 48 / throughput; per-run time comes from P0.
- **Physics code is untouched**, and this is a change to `experiments/` only.
- **Risks to handle:**
  1. *Recording race.* `record_run` appends to `results/run_log.csv` and rebuilds `docs/NOTEBOOK.md`, the
     report pack and the records browser. Four runners finishing together would race. Options: a lock file
     around the record step, or the simulation step in parallel and the record steps one at a time.
  2. *Determinism.* Changing the BLAS thread count can change floating-point summation order inside the
     sparse solves, so a run with 1 thread may not be bitwise equal to the same run with 4. Fix the thread
     count for all recorded runs (1), then re-check `tests/science/test_seed_determinism.m` with it. Earlier runs
     used the default thread count, so a replay of an old run might differ at round-off. This needs
     checking once, not assuming.
  3. *Container restarts.* The container restarted at 11:23 and 11:35 (the second while the session was active),
     killing run 46 twice; cause not found (memory ruled out: a dx 10 µm probe peaked at 909 MB of 16 GB).
     **Done:** `run_snapshot_series` now checkpoints at every snapshot and resumes on relaunch, bitwise equal
     (docs/RUN_RECORDS.md rule 4), so a restart costs at most one snapshot interval per run. A batch runner
     still has to relaunch its unfinished runs after a restart.
  4. *Memory:* 16 GB. One dx 20 µm run is small, but measure peak memory in P0 before running 4 dx 10 µm runs.

### B. Make one run faster (algorithmic, not multi-core)

Only worth it if P0 shows these dominate. All of them change numerics at round-off or worse, so each needs its
science tests rerun and a recorded before/after comparison.

- **B1. Iterative solves with a warm start** (e.g. `pcg` from the previous step's field) instead of a fresh
  direct solve each step. The fields change little per step. *Unmeasured.* It changes results at the solver
  tolerance, so bitwise equality with past runs is lost; the tolerance must sit far below the model's
  sensitivity.
- **B2. Reuse the neighbour list across the 10 mechanics iterations** (a Verlet list with a skin distance)
  instead of 11 fresh searches. Exact if the skin covers the largest move per iteration. *Unmeasured.*
- **B3. Cache the matrix structure** of the PDE operators and update only the reaction diagonal. Exact.

### C. Not recommended

- Octave's `parallel` package (`pararrayfun`) inside a step: it forks processes per call, so the overhead is
  far larger than one step's work.
- Rewriting kernels as MEX/C++. CLAUDE.md allows it only for a proven bottleneck and on explicit instruction.

## Steps

- **P0 (measure):** run the Krogh/Gate 1 profile alone, then a 48 h probe with 1 and with 4 concurrent
  single-thread runs. Measure per-run time, throughput and peak memory, and check bitwise equality between
  thread counts.
- **P1 (if A is approved):** parallel batch runner in `experiments/` with the record step serialised, a unit
  test for the lock, and the determinism science test at the fixed thread count.
- **P2 (only if P0 shows a dominant kernel):** the matching B item, with its science tests and a recorded
  before/after comparison.

## Decisions for the researcher

1. Approve A, parallel runs, for Phase 3?
2. Fix all recorded runs to 1 BLAS thread? This is needed for bitwise determinism across batch sizes.
3. Record step: lock file, or run in parallel and record one at a time?
4. Consider B (single-run speed-ups) only after P0, or not at all?

## Researcher decisions (2026-12-02)

1. A, parallel runs: **approved**.
2. Every recorded run pinned to 1 BLAS thread: **yes**.
3. Recording: **lock file**; each run records itself through `experiments/record_run.m` while holding the lock.
4. B, single-run speed-ups: **after profiling** one run (planned after run 46).

## Status (2026-12-02)
- 1–3 implemented: `experiments/run_phase_sweep.m` (workers via `run_sweep_job.m`, `OMP_NUM_THREADS=1`
  under Octave, `-singleCompThread` under MATLAB) and `src/sweeps/acquire_dir_lock.m` in `record_run.m`.
  Checked by `tests/unit/test_acquire_dir_lock.m` (hold, timeout, release) and
  `tests/science/test_phase_sweep_parallel.m` (3 runs on 2 workers, one record each, rerun relaunches nothing).
- Not yet checked: two runs recording in the same second (the lock test covers contention directly, the
  sweep test did not happen to collide), and whether 1 BLAS thread changes trajectories bitwise against
  earlier multi-thread runs. The headline results are rerun on the final model anyway.
