function run_id = run_snapshot_series(hypothesis, params, root)
%% ========================================================================
% FILE:         experiments/run_snapshot_series.m
% ROLE:         Run one seeded trajectory with periodic snapshots and record it completely, whether it finishes or crashes.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — top-level runner (see src/ module headers)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m, src/engine/{init_simulation_state, step_simulation}.m,
%                        src/metrics/compute_growth_metrics.m, src/sweeps/{get_git_provenance, hash_params, hash_code_tree}.m,
%                        experiments/{record_run, save_checkpoint}.m
%   - Downstream Callers:developer; experiments/run_baseline_demo.m
%   - Coupled Modules:   results/run_log.csv, docs/NOTEBOOK.md, docs/EXPERIMENT_LOG.md, docs/RUN_RECORDS.md
%   - Verification Test: tests/unit/test_run_snapshot_series.m, tests/unit/test_run_records_integrity.m,
%                        tests/science/test_checkpoint_resume.m
%
% INPUTS:       hypothesis — non-empty text; params (optional, default_params()); root (optional,
%               this repo) — the Git+DVC repo that receives the record
% OUTPUTS:      run_id. Completed: <run>/snapshots.mat(.dvc), metrics.status = 'completed'.
%               Crashed: <run>/crash_state.mat(.dvc) with the last good state, snapshots and
%               history so far, metrics.status = 'crashed' + crashed_at_h, error id/message,
%               then the original error is rethrown. Both: manifest, log row, REPORT.md, NOTEBOOK.md.
% ASSUMPTIONS:  Refuses to start with uncommitted simulation code (src, config, experiments);
%               record_run refuses if that code changed meanwhile. Records/docs may change mid-run.
%               Checkpoint/resume: at every snapshot the loop state (state, history, snapshots, step, RNG
%               state, runtime) goes to results/checkpoints/<params hash>_<code tree hash>.mat. Relaunching the
%               same params on the same simulation code resumes from it, even after commits to docs or
%               analysis, bitwise equal to an uninterrupted run
%               (tests/science/test_checkpoint_resume.m), so a container restart costs at most one snapshot
%               interval. The checkpoint is deleted once the run is recorded (completed or crashed).
% ========================================================================
here = fileparts(mfilename('fullpath'));
repo = fileparts(here);
addpath(genpath(fullfile(repo, 'src')), fullfile(repo, 'config'), fullfile(repo, 'analysis'), here);
if nargin < 3, root = repo; end
if nargin < 2, params = default_params(); end
if ~ischar(hypothesis) || isempty(strtrim(hypothesis))
    error('run_snapshot_series:hypothesis', 'State a hypothesis before running.');
end
g0 = get_git_provenance(root);
g0.dirty = code_changed_since(root, 'HEAD', {'src', 'config', 'experiments'});
g0.dirty_scope = 'src config experiments';
if g0.dirty || strcmp(g0.commit, 'unknown')
    error('run_snapshot_series:dirty', 'Commit the simulation code (src, config, experiments) before a recorded run.');
end

dt = params.time.dt_bio;
snap_every = round(params.time.snapshot_interval / dt);
save_every = round(params.time.save_interval / dt);
t0 = tic;
code_key = hash_code_tree(root, {'src', 'config', 'experiments'});
ck_file = fullfile(root, 'results', 'checkpoints', [hash_params(params) '_' code_key(1:12) '.mat']);   % same params, same simulation code
if exist(ck_file, 'file')
    C = load(ck_file);                                    % resume: a container restart killed an earlier launch
    state = C.state; history = C.history; snaps = C.snaps; k0 = C.k; t_before = C.runtime_sec; rng(C.rng_state);
    fprintf('Resuming from checkpoint at t = %g h (%s)\n', state.t, ck_file);
else
    state = init_simulation_state(params);
    history = compute_growth_metrics(state, params);
    snaps = struct('t', {}, 'cells', {}, 'c', {}, 'v', {}, 'host_bed', {}, 'vessels', {});
    k0 = 0; t_before = 0;
end
try
    for k = k0 + 1:round(params.time.t_end / dt)
        next = step_simulation(state, params);
        if mod(k, save_every) == 0, history(end + 1, 1) = compute_growth_metrics(next, params); end %#ok<AGROW>
        if mod(k, snap_every) == 0
            snaps(end + 1) = struct('t', next.t, 'cells', next.cells, 'c', next.fields.c, ...
                                    'v', next.fields.v, 'host_bed', next.fields.host_bed, 'vessels', next.vessels); %#ok<AGROW>
            fprintf('t = %5.0f h  D = %.3f mm\n', next.t, 2 * history(end).R_eff);
            save_checkpoint(ck_file, struct('state', next, 'history', {history}, 'snaps', {snaps}, 'k', k, ...
                                            'rng_state', rng, 'runtime_sec', t_before + toc(t0)));
        end
        state = next;                                     % committed only once the step is fully processed
    end
catch err
    run = summarise(history, hypothesis, t_before + toc(t0), 'crashed');
    run.metrics.crashed_at_h = state.t;                   % time of the last good state; the failing step started there
    run.metrics.error_identifier = err.identifier;
    run.metrics.error_message = err.message;
    results = struct('history', history, 'snapshots', snaps, 'final_state', state);
    meta = record_run(root, g0, params, run, results, 'crash_state.mat');
    delete_checkpoint(ck_file);                           % a model error would recur on resume
    fprintf('run %s CRASHED at t = %g h (%s); record written. NEXT: EXPERIMENT_LOG entry with the crash diagnosis.\n', ...
        meta.run_id, state.t, err.identifier);
    rethrow(err);
end
run = summarise(history, hypothesis, t_before + toc(t0), 'completed');
results = struct('history', history, 'snapshots', snaps, 'final_state', state);
meta = record_run(root, g0, params, run, results, 'snapshots.mat');
delete_checkpoint(ck_file);
run_id = meta.run_id;
fprintf('run %s: D = %.3f mm, %.0f s. NEXT: EXPERIMENT_LOG entry, commit results/ + docs/, dvc push.\n', ...
    run_id, run.metrics.D_end_mm, run.runtime_sec);
end

function delete_checkpoint(f)
if exist(f, 'file'), delete(f); end
end

function run = summarise(history, hypothesis, runtime_sec, status)
t = [history.t]; R = [history.R_eff];
run.hypothesis = hypothesis;
run.runtime_sec = runtime_sec;
run.metrics = struct('status', status, 'D_end_mm', 2 * R(end), 't_end_h', t(end), ...
    'N_prolif', history(end).N_prolif, 'N_hyp', history(end).N_hyp, 'N_nec', history(end).N_nec);
late = t >= t(end) - 200;
if nnz(late) >= 2                                         % a slope needs two points
    q = polyfit(t(late), R(late), 1);
    run.metrics.dRdt_late_um_per_h = 1e3 * q(1);
end
end
