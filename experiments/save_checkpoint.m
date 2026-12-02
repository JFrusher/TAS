function save_checkpoint(path, ck)
%% ========================================================================
% FILE:         experiments/save_checkpoint.m
% ROLE:         Write a run checkpoint atomically (temporary file, then rename), so an interrupted write never
%               leaves a truncated checkpoint behind.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure I/O utility
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   experiments/run_snapshot_series.m (loop state at each snapshot)
%   - Downstream Callers:experiments/run_snapshot_series.m (resumes by loading the file it wrote)
%   - Coupled Modules:   src/sweeps/hash_params.m (names the file with the params hash and commit). Lives in
%                        experiments/, not src/sweeps/, because it runs inside the runner's time loop (CLAUDE.md §2)
%   - Verification Test: tests/unit/test_save_checkpoint.m; tests/science/test_checkpoint_resume.m
%
% INPUTS:       path — target .mat path (its folder is created if missing); ck — struct, one variable per field
% OUTPUTS:      path holds ck's fields; no path.tmp is left behind
% ASSUMPTIONS:  The rename is atomic because the temporary file sits in the same folder (same file system).
%               A container restart mid-write leaves at most a stale path.tmp, which the next save replaces.
% ========================================================================
if ~isstruct(ck) || ~isscalar(ck)
    error('save_checkpoint:ck', 'Checkpoint must be a scalar struct.');
end
d = fileparts(path);
if ~exist(d, 'dir'), mkdir(d); end
tmp = [path '.tmp'];
save('-v7', tmp, '-struct', 'ck');
[ok, msg] = movefile(tmp, path, 'f');
if ~ok, error('save_checkpoint:rename', 'Could not move %s into place: %s', tmp, msg); end
end
