function run_id = run_baseline_demo(hypothesis, params, root)
%% ========================================================================
% FILE:         experiments/run_baseline_demo.m
% ROLE:         Run the seeded baseline (p_sprout = 0) trajectory with a single end-of-run snapshot and record it.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — top-level runner (see src/ module headers)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m, experiments/run_snapshot_series.m
%   - Downstream Callers:developer
%   - Coupled Modules:   results/run_log.csv, docs/NOTEBOOK.md, docs/EXPERIMENT_LOG.md
%   - Verification Test: tests/unit/test_run_snapshot_series.m
%
% INPUTS:       hypothesis — non-empty text; params, root optional (as run_snapshot_series)
% OUTPUTS:      run_id (crashes are recorded and rethrown by run_snapshot_series)
% ASSUMPTIONS:  Same loop, crash handling and recording rules as run_snapshot_series (one way).
% ========================================================================
here = fileparts(mfilename('fullpath'));
addpath(fullfile(fileparts(here), 'config'), here);
if nargin < 2, params = default_params(); end
params.time.snapshot_interval = params.time.t_end;       % one snapshot, at the end
if nargin < 3
    run_id = run_snapshot_series(hypothesis, params);
else
    run_id = run_snapshot_series(hypothesis, params, root);
end
end
