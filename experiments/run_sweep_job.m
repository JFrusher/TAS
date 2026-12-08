function run_sweep_job(job_file)
%% ========================================================================
% FILE:         experiments/run_sweep_job.m
% ROLE:         Worker entry point: run one sweep job (a saved hypothesis + params) through run_snapshot_series.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — orchestration
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   job .mat written by experiments/run_phase_sweep.m (hypothesis, params, root)
%   - Downstream Callers:experiments/run_phase_sweep.m (one worker process per job)
%   - Coupled Modules:   experiments/run_snapshot_series.m (records the run, checkpoints, resumes)
%   - Verification Test: tests/science/test_phase_sweep_parallel.m
%
% INPUTS:       job_file — path to the job .mat
% ASSUMPTIONS:  Errors propagate (the process exits non-zero); a crashed run is already recorded by
%               run_snapshot_series, which prints its final "NEXT:" line in both recorded cases.
% ========================================================================
here = fileparts(mfilename('fullpath'));
addpath(here);
J = load(job_file);
run_snapshot_series(J.hypothesis, J.params, J.root);
end
