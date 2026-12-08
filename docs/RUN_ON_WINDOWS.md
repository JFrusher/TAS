# Running sweeps on a Windows computer

The recorded runners work on Windows with GNU Octave. Each run writes its records, and its data goes to the DVC remote in
your OneDrive folder, so nothing is stranded in a cloud container.

Check first that your employer allows long CPU-heavy jobs on the machine. A sweep keeps every core busy for hours.

## 1. Install (once)

| Tool | Where | Without admin rights |
|---|---|---|
| GNU Octave 8 or later | octave.org → Download → Windows | Use the `.zip` (or `.7z`) archive instead of the installer: unpack it anywhere, then start `octave.bat` |
| Git for Windows | git-scm.com | The "Portable" download; put its `cmd` folder on your user PATH |
| DVC | dvc.org → Install → Windows | `py -m pip install --user dvc`, then put the printed Scripts folder on your user PATH |

To change your user PATH without admin rights, open Start, search "Edit environment variables for your account",
choose Path, then New. Open a new Octave afterwards so it sees the change.

## 2. Get the repository and connect the data remote (once)

In a terminal (Git Bash or Command Prompt):

```
git clone https://github.com/JFrusher/TAS.git
cd TAS
git checkout claude/phase2-vasculature
dvc remote add --local -d onedrive "C:/Users/<you>/OneDrive/TAS-dvc"
```

The last line is the same as in `docs/RUN_RECORDS.md`: DVC writes into your OneDrive folder and the OneDrive client
uploads it.

## 3. Check the machine

In Octave:

```
cd C:/path/to/TAS
addpath('experiments'); check_run_machine
```

Every line should say PASS. A FAIL line names what is missing. The three worker lines matter most. They start an
Octave worker through the sweep's own launcher, check that its process can be found, that it can save a figure
without opening a window, and that it runs one BLAS thread. If one of them fails, send me the whole output.

## 4. Run a sweep

Claude prepares the sweep script (hypothesis, jobs, number of workers) and you approve the hypothesis, as for
every run. Then in Octave:

```
cd C:/path/to/TAS
run('<the sweep script>.m')
```

- Use at most the number of physical cores minus one, so the laptop stays usable.
- Set Windows power options so the laptop does not sleep while plugged in. A sweep pauses while the laptop sleeps.
- If the laptop restarts or Octave is closed, run the same script again. Finished runs are kept, and unfinished
  ones resume from their last checkpoint. Restarts do not count against the relaunch limit.
- Do not edit `src/`, `config/` or `experiments/` while a sweep runs: a run refuses to record if that code changed.

### The current queue (2026-12-08)

Run E4 first (researcher, 2026-12-08), then the k_reg and vascular ablation script, then
`experiments/run_windows_e5_e9.m` (E5, E5b, E6/E7, E9 and E8a: runs 90–144, 55 runs, one sweep after another). Start the
last only once Claude has confirmed that E4 passed. Keep `n_workers = 3` on a
4-core PC.

`experiments/run_windows_kreg_vascular.m` runs the approved k_reg sweep (runs 81–86) and the vascular ablations
(60–62, 66–68, 72–80), 21 runs in all. Set `n_workers` on its first code line to your physical cores minus one,
then `run('experiments/run_windows_kreg_vascular.m')`. Each run takes about an hour or more of one core; the vascular
runs take longest.

`experiments/run_windows_e4.m` runs E4, the convergence check (runs 145–165), which gates E5 and E6. Its dx 10 µm
runs have four times the grid points and take several times longer than a default run.

## 5. Hand the results back

When the sweep prints its `NEXT:` line:

```
dvc push
git add results docs
git commit -m "Record sweep <name>"
git push
```

`dvc push` sends the data to OneDrive. The git push carries the small records (manifests, `run_log.csv`, reports),
which Claude then reads for the analysis.

## What is tested where

The runner's Windows paths (worker launch, process check, boot id) are exercised only by `check_run_machine` on
your computer. The unit and science tests run on Linux and use Linux shell commands, so run the test suite in the
cloud session, not on Windows.
