function run_id = run_snapshot_series(hypothesis)
%% ========================================================================
% FILE:         experiments/run_snapshot_series.m
% ROLE:         Run one seeded trajectory with 48 h snapshots and record it completely (data, DVC, manifest, log, figures, report, index).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — top-level runner (see src/ module headers)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m, src/engine/*, src/metrics/compute_growth_metrics.m,
%                        src/sweeps/{get_git_provenance, write_run_manifest, track_with_dvc, append_run_log}.m,
%                        analysis/{write_run_report, build_notebook_index}.m
%   - Downstream Callers:developer
%   - Coupled Modules:   results/run_log.csv, docs/NOTEBOOK.md, docs/EXPERIMENT_LOG.md, docs/RUN_RECORDS.md
%   - Verification Test: tests/unit/test_run_records_integrity.m
%
% INPUTS:       hypothesis — non-empty text: what this run tests and what result would refute it
% OUTPUTS:      run_id; results/runs/<run_id>/{snapshots.mat(.dvc), run_manifest.json, figures/, REPORT.md};
%               one row in results/run_log.csv; docs/NOTEBOOK.md rebuilt
% ASSUMPTIONS:  Refuses to start on a dirty Git tree and to record if HEAD moved during the
%               run (docs/RUN_RECORDS.md). The EXPERIMENT_LOG entry is written afterwards.
% ========================================================================
root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'analysis'));
if ~ischar(hypothesis) || isempty(strtrim(hypothesis))
    error('run_snapshot_series:hypothesis', 'State a hypothesis before running.');
end
g0 = get_git_provenance(root);
if g0.dirty
    error('run_snapshot_series:dirty', 'Commit all changes before a recorded run (git tree is dirty or not a repo).');
end

params = default_params();
snap_every = round(48 / params.time.dt_bio);
save_every = round(params.time.save_interval / params.time.dt_bio);
t0 = tic;
state = init_simulation_state(params);
history = compute_growth_metrics(state, params);
snaps = struct('t', {}, 'cells', {}, 'c', {}, 'v', {}, 'host_bed', {});
for k = 1:round(params.time.t_end / params.time.dt_bio)
    state = step_simulation(state, params);
    if mod(k, save_every) == 0, history(end + 1, 1) = compute_growth_metrics(state, params); end %#ok<AGROW>
    if mod(k, snap_every) == 0
        snaps(end + 1) = struct('t', state.t, 'cells', state.cells, 'c', state.fields.c, ...
                                'v', state.fields.v, 'host_bed', state.fields.host_bed); %#ok<AGROW>
        fprintf('t = %5.0f h  D = %.3f mm\n', state.t, 2 * history(end).R_eff);
    end
end
runtime_sec = toc(t0);

g1 = get_git_provenance(root);
if ~strcmp(g1.commit, g0.commit) || g1.dirty
    error('run_snapshot_series:moved', 'Git HEAD changed or tree got dirty during the run; record refused.');
end
t = [history.t]; R = [history.R_eff];
late = t >= t(end) - 200;
slope = polyfit(t(late), R(late), 1);
run.outputs = {'snapshots.mat'};
run.runtime_sec = runtime_sec;
run.hypothesis = hypothesis;
run.metrics = struct('D_end_mm', 2 * R(end), 'dRdt_late_um_per_h', 1e3 * slope(1), 't_end_h', t(end), ...
    'N_prolif', history(end).N_prolif, 'N_hyp', history(end).N_hyp, 'N_nec', history(end).N_nec);
meta = write_run_manifest(fullfile(root, 'results', 'runs'), root, params, run);
results = struct('history', history, 'snapshots', snaps, 'final_state', state);
save(meta.outputs{1}, 'results', 'params', 'meta', '-v7');
track_with_dvc(meta.outputs{1});
append_run_log(fullfile(root, 'results', 'run_log.csv'), meta);
write_run_report(meta.out_dir, params);
build_notebook_index(root);
run_id = meta.run_id;
fprintf('run %s: D = %.3f mm, late dR/dt = %.3f um/h, %.0f s\n', run_id, 2 * R(end), 1e3 * slope(1), runtime_sec);
fprintf('NEXT: add the EXPERIMENT_LOG entry for %s, commit results/ + docs/, then dvc push.\n', run_id);
end
