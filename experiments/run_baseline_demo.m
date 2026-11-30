%% ========================================================================
% FILE:         experiments/run_baseline_demo.m
% ROLE:         Run the seeded baseline (p_sprout = 0) trajectory and save it with full provenance.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — top-level runner (see src/ module headers)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m, src/engine/run_single_simulation.m,
%                        src/sweeps/write_run_manifest.m, src/sweeps/append_run_log.m
%   - Downstream Callers:developer; analysis/*.m (read results/runs/<run_id>/baseline.mat)
%   - Coupled Modules:   results/run_log.csv, docs/EXPERIMENT_LOG.md
%   - Verification Test: tests/science/test_krogh_diffusion_limit.m (same trajectory)
%
% INPUTS:       none
% OUTPUTS:      results/runs/<run_id>/{baseline.mat, run_manifest.json}; one row in results/run_log.csv
% ASSUMPTIONS:  Provenance is written once, after the run (never inside the time loop).
% ========================================================================
root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'));

params = default_params();
t0 = tic;
[state, history] = run_single_simulation(params);
runtime_sec = toc(t0);

final = history(end);
run.outputs = {'baseline.mat'};
run.runtime_sec = runtime_sec;
run.metrics = struct('plateau_diameter_mm', 2 * final.R_eff, 't_end_h', final.t, ...
    'N_prolif', final.N_prolif, 'N_hyp', final.N_hyp, 'N_nec', final.N_nec);
meta = write_run_manifest(fullfile(root, 'results', 'runs'), root, params, run);

results = struct('history', history, 'final_state', state);
save(meta.outputs{1}, 'results', 'params', 'meta');   % CLAUDE.md section 5: results + params + meta
append_run_log(fullfile(root, 'results', 'run_log.csv'), meta);
fprintf('run %s: D = %.3f mm, %.0f s, manifest %s\n', meta.run_id, 2 * final.R_eff, runtime_sec, meta.manifest_path);
