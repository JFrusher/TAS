function run_id = run_baseline_demo(hypothesis)
%% ========================================================================
% FILE:         experiments/run_baseline_demo.m
% ROLE:         Run the seeded baseline (p_sprout = 0) trajectory without snapshots and record it completely.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — top-level runner (see src/ module headers)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m, src/engine/run_single_simulation.m,
%                        src/sweeps/{get_git_provenance, write_run_manifest, track_with_dvc, append_run_log}.m,
%                        analysis/{write_run_report, build_notebook_index}.m
%   - Downstream Callers:developer
%   - Coupled Modules:   results/run_log.csv, docs/NOTEBOOK.md, docs/EXPERIMENT_LOG.md
%   - Verification Test: tests/unit/test_run_records_integrity.m
%
% INPUTS:       hypothesis — non-empty text
% OUTPUTS:      run_id; results/runs/<run_id>/{baseline.mat(.dvc), run_manifest.json, REPORT.md}; log row; index
% ASSUMPTIONS:  Same recording rules as experiments/run_snapshot_series.m (clean tree, HEAD fixed).
% ========================================================================
root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'analysis'));
if ~ischar(hypothesis) || isempty(strtrim(hypothesis))
    error('run_baseline_demo:hypothesis', 'State a hypothesis before running.');
end
g0 = get_git_provenance(root);
if g0.dirty
    error('run_baseline_demo:dirty', 'Commit all changes before a recorded run.');
end
params = default_params();
t0 = tic;
[state, history] = run_single_simulation(params);
runtime_sec = toc(t0);
g1 = get_git_provenance(root);
if ~strcmp(g1.commit, g0.commit) || g1.dirty
    error('run_baseline_demo:moved', 'Git HEAD changed or tree got dirty during the run; record refused.');
end
final = history(end);
run.outputs = {'baseline.mat'};
run.runtime_sec = runtime_sec;
run.hypothesis = hypothesis;
run.metrics = struct('D_end_mm', 2 * final.R_eff, 't_end_h', final.t, ...
    'N_prolif', final.N_prolif, 'N_hyp', final.N_hyp, 'N_nec', final.N_nec);
meta = write_run_manifest(fullfile(root, 'results', 'runs'), root, params, run);
results = struct('history', history, 'final_state', state);
save(meta.outputs{1}, 'results', 'params', 'meta', '-v7');
track_with_dvc(meta.outputs{1});
append_run_log(fullfile(root, 'results', 'run_log.csv'), meta);
write_run_report(meta.out_dir, params);
build_notebook_index(root);
run_id = meta.run_id;
fprintf('run %s: D = %.3f mm. NEXT: EXPERIMENT_LOG entry, commit, dvc push.\n', run_id, 2 * final.R_eff);
end
