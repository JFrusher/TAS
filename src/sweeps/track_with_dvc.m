function pointer = track_with_dvc(data_path)
%% ========================================================================
% FILE:         src/sweeps/track_with_dvc.m
% ROLE:         Put one data file under DVC control and return its committed pointer path.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — provenance utility (DVC content-addressed data tracking)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   experiments/run_snapshot_series.m (saved .mat); dvc executable on PATH
%   - Downstream Callers:experiments/run_snapshot_series.m, experiments/run_baseline_demo.m
%   - Coupled Modules:   docs/RUN_RECORDS.md (dvc push to the OneDrive remote)
%   - Verification Test: tests/unit/test_track_with_dvc.m
%
% INPUTS:       data_path — file inside a DVC-initialised Git repo
% OUTPUTS:      pointer — '<data_path>.dvc' (small text file to commit)
% ASSUMPTIONS:  dvc add only hashes into the local cache; pushing to the remote is a
%               separate, deliberate step (docs/RUN_RECORDS.md). Failure is an error.
% ========================================================================
[folder, name, ext] = fileparts(data_path);
[st, out] = system(sprintf('cd "%s" && dvc add -q "%s" 2>&1', folder, [name, ext]));
pointer = [data_path, '.dvc'];
if st ~= 0 || ~exist(pointer, 'file')
    error('track_with_dvc:failed', 'dvc add failed for %s: %s', data_path, strtrim(out));
end
end
