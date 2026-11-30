%% ========================================================================
% FILE:         tests/unit/test_code_changed_since.m
% ROLE:         Unit-test every branch and edge case of src/sweeps/code_changed_since.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/code_changed_since.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

repo = tempname(); mkdir(fullfile(repo, 'src')); mkdir(fullfile(repo, 'docs'));
sh = @(c) system(sprintf('cd "%s" && %s', repo, c));
fid = fopen(fullfile(repo, 'src', 'a.m'), 'w'); fprintf(fid, 'x = 1;\n'); fclose(fid);
sh('git init -q && git add -A && git -c user.name=t -c user.email=t@t commit -q -m c0');
[~, c0] = system(sprintf('git -C "%s" rev-parse HEAD', repo)); c0 = strtrim(c0);

%% Clean: no change vs HEAD or vs the commit
assert(~code_changed_since(repo, 'HEAD', {'src'}) && ~code_changed_since(repo, c0, {'src'}));

%% Docs change (outside the paths), committed or not: not a code change
fid = fopen(fullfile(repo, 'docs', 'n.md'), 'w'); fclose(fid);
assert(~code_changed_since(repo, c0, {'src'}));
sh('git add -A && git -c user.name=t -c user.email=t@t commit -q -m docs');
assert(~code_changed_since(repo, c0, {'src'}));

%% Untracked, uncommitted and committed code changes all count
fid = fopen(fullfile(repo, 'src', 'b.m'), 'w'); fclose(fid);
assert(code_changed_since(repo, 'HEAD', {'src'}));                 % untracked
delete(fullfile(repo, 'src', 'b.m'));
fid = fopen(fullfile(repo, 'src', 'a.m'), 'a'); fprintf(fid, 'y = 2;\n'); fclose(fid);
assert(code_changed_since(repo, 'HEAD', {'src'}));                 % uncommitted edit
sh('git add -A && git -c user.name=t -c user.email=t@t commit -q -m code');
assert(~code_changed_since(repo, 'HEAD', {'src'}) && code_changed_since(repo, c0, {'src'}));   % committed since c0

%% Git failure (unknown commit, or not a repo) counts as changed
assert(code_changed_since(repo, repmat('0', 1, 40), {'src'}));
nr = tempname(); mkdir(nr);
assert(code_changed_since(nr, 'HEAD', {'src'}));
rmdir(repo, 's'); rmdir(nr, 's');
