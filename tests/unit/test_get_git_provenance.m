%% ========================================================================
% FILE:         tests/unit/test_get_git_provenance.m
% ROLE:         Unit-test every branch and edge case of src/sweeps/get_git_provenance.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/get_git_provenance.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

tmp = tempname(); mkdir(tmp);
git = @(args) system(sprintf('git -C "%s" %s', tmp, args));

%% Outside a Git worktree: explicit unknowns, flagged dirty
g = get_git_provenance(tmp);
assert(strcmp(g.commit, 'unknown') && strcmp(g.short_commit, 'unknown') && strcmp(g.branch, 'unknown') && g.dirty);

%% Worktree with no commits: still unknown commit, flagged dirty
git('init -q');
g = get_git_provenance(tmp);
assert(strcmp(g.commit, 'unknown') && g.dirty);

%% Clean worktree after a commit
fid = fopen(fullfile(tmp, 'f.txt'), 'w'); fprintf(fid, 'a\n'); fclose(fid);
git('add f.txt');
git('-c user.name=t -c user.email=t@t commit -q -m init');
g = get_git_provenance(tmp);
assert(numel(g.commit) == 40 && strncmp(g.commit, g.short_commit, numel(g.short_commit)) && ~g.dirty);
assert(~isempty(g.branch) && ~strcmp(g.branch, 'unknown'));

%% Uncommitted change makes it dirty
fid = fopen(fullfile(tmp, 'f.txt'), 'a'); fprintf(fid, 'b\n'); fclose(fid);
assert(get_git_provenance(tmp).dirty);
rmdir(tmp, 's');
