%% ========================================================================
% FILE:         experiments/run_snapshot_series.m
% ROLE:         Run one seeded trajectory, keep 48 h spatial snapshots, and save it with full provenance.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — top-level runner (see src/ module headers)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m, src/engine/init_simulation_state.m, src/engine/step_simulation.m,
%                        src/metrics/compute_growth_metrics.m, src/sweeps/write_run_manifest.m, src/sweeps/append_run_log.m
%   - Downstream Callers:developer; analysis scripts reading results/runs/<run_id>/snapshots.mat
%   - Coupled Modules:   results/run_log.csv, docs/EXPERIMENT_LOG.md
%   - Verification Test: tests/science/test_seed_determinism.m (trajectory reproducibility)
%
% INPUTS:       none (edit params below only through config/default_params.m)
% OUTPUTS:      results/runs/<run_id>/{snapshots.mat, run_manifest.json}; one row in results/run_log.csv
% ASSUMPTIONS:  Snapshot every 48 h, metrics every save_interval. Provenance written once, after the run.
% ========================================================================
root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'));

params = default_params();
snap_every = round(48 / params.time.dt_bio);
save_every = round(params.time.save_interval / params.time.dt_bio);
t0 = tic;
state = init_simulation_state(params);
history = compute_growth_metrics(state, params);
snaps = struct('t', {}, 'cells', {}, 'c', {}, 'v', {}, 'host_bed', {});
for k = 1:round(params.time.t_end / params.time.dt_bio)
    state = step_simulation(state, params);
    if mod(k, save_every) == 0, history(end + 1, 1) = compute_growth_metrics(state, params); end %#ok<SAGROW>
    if mod(k, snap_every) == 0
        snaps(end + 1) = struct('t', state.t, 'cells', state.cells, 'c', state.fields.c, ...
                                'v', state.fields.v, 'host_bed', state.fields.host_bed); %#ok<SAGROW>
        fprintf('t = %5.0f h  D = %.3f mm\n', state.t, 2 * history(end).R_eff);
    end
end
runtime_sec = toc(t0);

t = [history.t]; R = [history.R_eff];
late = t >= t(end) - 200;
slope = polyfit(t(late), R(late), 1);
run.outputs = {'snapshots.mat'};
run.runtime_sec = runtime_sec;
run.metrics = struct('D_end_mm', 2 * R(end), 'dRdt_late_um_per_h', 1e3 * slope(1), 't_end_h', t(end), ...
    'N_prolif', history(end).N_prolif, 'N_hyp', history(end).N_hyp, 'N_nec', history(end).N_nec);
meta = write_run_manifest(fullfile(root, 'results', 'runs'), root, params, run);
results = struct('history', history, 'snapshots', snaps, 'final_state', state);
save(meta.outputs{1}, 'results', 'params', 'meta', '-v7');
append_run_log(fullfile(root, 'results', 'run_log.csv'), meta);
fprintf('run %s: D = %.3f mm, late dR/dt = %.3f um/h, %.0f s\n', meta.run_id, 2 * R(end), 1e3 * slope(1), runtime_sec);
