# RUN_RECORDS.md — how every run is recorded

Goal: every simulation run can be found, understood and reproduced later. That means code commit, parameters, seed, data, figures, the reasoning behind it, and the conclusion. The rules are enforced by code and by a test, not by memory.

## What exists for each run

| Item | Where | Written by | Stored in |
|---|---|---|---|
| Provenance (commit, dirty flag, params + SHA-256, seed, env, hypothesis, metrics) | `results/runs/<run_id>/run_manifest.json` | `src/sweeps/write_run_manifest.m` | Git |
| One summary row | `results/run_log.csv` | `src/sweeps/append_run_log.m` | Git |
| Heavy data (`*.mat`) | `results/runs/<run_id>/*.mat` | runner | **DVC** (pointer `*.mat.dvc` in Git) |
| Standard figures | `results/runs/<run_id>/figures/*.png` | `analysis/plot_*.m` | Git |
| Report (metrics table, figures, file status) | `results/runs/<run_id>/REPORT.md` | `analysis/write_run_report.m` | Git |
| Chronological index | `docs/NOTEBOOK.md` | `analysis/build_notebook_index.m` | Git |
| Report pack (cross-run figures PNG 300 dpi + PDF, `runs_table.csv/.md`, `EVIDENCE_CHAIN.md`) | `docs/report/` | `analysis/build_report_pack.m` (every recorded run) | Git |
| **Decision evidence**: one figure (PNG 300 dpi + PDF) and statistics (n, mean, SD, 95 % t-CI; ANOVA across levels) per modelling decision, with the runs behind it | `docs/report/decisions/{DECISIONS.md, stats.csv, anova.csv, events.csv, figures/}` | `analysis/build_decision_evidence.m` (decisions listed in `analysis/decision_registry.m`) | Git |
| Literature verification (what was read, what is unverified, own derivations) | `docs/LITERATURE_NOTES.md` | Claude drafts, researcher reviews | Git |
| **Records browser**: searchable run table, run detail (metrics, log entry, figures, files + DVC status with copyable `dvc pull/push/status -c` commands), multi-run compare (parameter diff, commit diff link, overlaid D(t), roughness, cavity) | `docs/browser/index.html`; open in any browser from your clone, works offline | `analysis/build_records_browser.m` + template `analysis/records_browser.html` | Git |
| Reasoning: hypothesis, change, evidence, takeaway | `docs/EXPERIMENT_LOG.md` | Claude drafts, researcher approves | Git |

`run_id` = `<UTC yyyymmddTHHMMSSZ>_<first 8 hex of the param hash>`. It is the key that links all of the above.

## Rules (enforced)

1. **Commit the simulation code first.** The runners refuse to start if `src/`, `config/` or `experiments/` has uncommitted or untracked changes (`src/sweeps/code_changed_since.m`). Those three folders are what determine a trajectory. Records, docs, analysis and tests are excluded, so they can be committed while runs are in progress.
2. **State a hypothesis.** The runners and `write_run_manifest.m` refuse an empty hypothesis.
3. **Don't change simulation code mid-run.** `experiments/record_run.m` refuses to record if `src/`, `config/` or `experiments/` differs from the commit captured at start. That commit is what the manifest records, with `git.dirty_scope = "src config experiments"`. The check is the same for completed and crashed runs, so no record names the wrong code. Parallel runs and mid-run commits of docs or records are fine.
4. **Crashes record themselves.** If the time loop throws, the runner still writes the full record and then rethrows the original error, so the crash stays loud:
   - `crash_state.mat` holds the last *fully processed* state, the snapshots and the history so far, and gets a DVC pointer
   - the manifest gets `metrics.status = "crashed"`, `crashed_at_h` (time of the last good state), `error_identifier`, `error_message`, and the last D / dR/dt
   - the log row, `REPORT.md` (figures from the partial snapshots) and `NOTEBOOK.md` are written too

   Completed runs get `metrics.status = "completed"`.

   **A killed run is not a crash.** A container restart (SIGKILL) gives the runner no chance to record anything, so
   no record is written, which is correct, since the model did not fail. Instead the runner checkpoints: at every snapshot it
   writes its loop state (state, history, snapshots, step, RNG state, runtime) atomically to
   `results/checkpoints/<params hash>_<code hash>.mat` (ignored by Git), where the code hash covers only the
   committed `src/`, `config/` and `experiments/` trees (`src/sweeps/hash_code_tree.m`). **Relaunch the same runner
   with the same params on the same simulation code and it resumes from the checkpoint**, even after commits to docs,
   analysis or records (run 46 lost 480 h when the key was the whole commit), ending bitwise equal to an uninterrupted run
   (`tests/science/test_checkpoint_resume.m` kills a run with `kill -9` and checks this). The record's
   `runtime_sec` includes the time before the kill. A restart therefore costs at most one snapshot interval of
   work. The checkpoint is deleted once the run records (completed or crashed: a model error would recur on
   resume). After a code change the commit differs, so a stale checkpoint is never resumed into new code. Delete
   it by hand if it is no longer wanted.
5. **Data goes through DVC.** The runner calls `track_with_dvc.m` on every `.mat` it saves.
6. **Every run gets a complete log entry.** `tests/unit/test_run_records_integrity.m` fails the suite unless every `run_log.csv` row has all of these:
   - a manifest matching the row
   - a `REPORT.md` whose figure links resolve
   - a `.dvc` pointer for every `.mat`
   - an `EXPERIMENT_LOG.md` entry with an `Author` line and a non-pending `Takeaway`
   - a row in an up-to-date `docs/NOTEBOOK.md`

   It also fails on run folders that have no log row. From run J (`20261130T123220Z_92068ce4`) on, every manifest must carry `metrics.status`, and a crashed run's `Takeaway` must give the crash diagnosis (it must mention the crash).

## Per-run workflow

```matlab
run_snapshot_series('Hypothesis: ... ; refuted if ...')   % from MATLAB in the repo root; optional (hypothesis, params, root)
```
1. The runner saves data, the DVC pointer, the manifest, the log row, the figures, `REPORT.md` and the rebuilt `NOTEBOOK.md`.
2. Claude drafts the entry in `docs/EXPERIMENT_LOG.md` (template inside), with `- **Author:** Claude (draft), <date>`. You review it and edit the author line to record approval, e.g. `Claude (draft), approved by <you> <date>`.
3. Run `analysis/rebuild_run_records(pwd)` so `NOTEBOOK.md` shows the entry as complete.
4. Run the suite (`tests/run_all_tests.m`). The integrity test must pass.
5. Commit `results/`, `docs/` and the `.dvc` pointers, then push the data (below).

## DVC remote on OneDrive (one-time, per computer)

DVC has no OneDrive backend. Use a **local remote inside your OneDrive-synced folder**; the OneDrive client uploads it.

```bash
pip install dvc
```
```bash
dvc remote add --local -d onedrive "C:/Users/<you>/OneDrive/TAS-dvc"
```
`--local` writes the path to `.dvc/config.local`, which Git does not track, because the path differs on each computer. Each machine sets its own path to the same OneDrive folder.

Push data after committing:
```bash
dvc push
```
Get data for a checked-out commit:
```bash
dvc pull
```

Data created in a cloud/CI container exists only in that container's `.dvc/cache` until it is pushed from a machine that can reach the remote. Two ways to keep it:
- Attach your computer to the session (Claude Code Remote Control) so `dvc push` runs there.
- Regenerate it on your machine from the manifest's commit and seed. Runs are bit-for-bit deterministic, and `run_E` reproduced `run_D` exactly.

## Back-filling and repair

- Regenerate all reports, the index, the report pack and the browser: `analysis/rebuild_run_records(pwd)`. It is idempotent and reads only `results/`.
- For a thesis or paper: `docs/report/EVIDENCE_CHAIN.md` is the reasoning trail (hypothesis → change → evidence → takeaway, with each run's figures). `docs/report/figures/*.pdf` are vector figures, and `runs_table.csv` imports into a spreadsheet or LaTeX.
- Runs recorded after the fact (A–F, H, J) have manifests built from a Git worktree at the commit they actually ran. `metrics.executed_utc` gives the execution time and `metrics.note` says they were registered retroactively.

## Tools needed

- MATLAB R2017b+ (or Octave 8).
- `git` and `dvc` on `PATH`; `tests/unit/test_track_with_dvc.m` needs both.
- A JVM for UTC time and SHA-256. It is on by default in MATLAB; Octave needs it too.
