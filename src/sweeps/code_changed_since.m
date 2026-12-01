function changed = code_changed_since(repo_dir, commit, paths)
%% ========================================================================
% FILE:         src/sweeps/code_changed_since.m
% ROLE:         Report whether any file under the given paths differs from a commit (committed, uncommitted or untracked).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — provenance utility
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   caller-supplied repo_dir, commit, paths; system git executable
%   - Downstream Callers:experiments/run_snapshot_series.m (start), experiments/record_run.m (record time)
%   - Coupled Modules:   src/sweeps/get_git_provenance.m
%   - Verification Test: tests/unit/test_code_changed_since.m
%
% INPUTS:       repo_dir; commit — any revision (e.g. 'HEAD' or a hash); paths — cellstr of
%               repo-relative paths that determine a run (src, config, experiments)
% OUTPUTS:      changed — true if those paths differ from commit, or if git cannot answer
% ASSUMPTIONS:  Records (results/, docs/), analysis/ and tests/ do not change a trajectory, so
%               they may change during a run. Any git failure counts as changed (fail safe).
% ========================================================================
spec = strjoin(cellfun(@(p) ['"' p '"'], paths, 'UniformOutput', false), ' ');
st = system(sprintf('git -C "%s" diff --quiet %s -- %s 2>&1', repo_dir, commit, spec));
[st2, untracked] = system(sprintf('git -C "%s" ls-files --others --exclude-standard -- %s 2>&1', repo_dir, spec));
changed = st ~= 0 || st2 ~= 0 || ~isempty(strtrim(untracked));
end
