%% ========================================================================
% FILE:         tests/unit/test_hash_code_tree.m
% ROLE:         Unit-test every branch and edge case of src/sweeps/hash_code_tree.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/hash_code_tree.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')));
repo = tempname(); mkdir(fullfile(repo, 'src')); mkdir(fullfile(repo, 'docs'));
sh = @(c) system(sprintf('cd "%s" && %s', repo, c));
fid = fopen(fullfile(repo, 'src/a.m'), 'w'); fprintf(fid, 'x = 1;\n'); fclose(fid);
sh('git init -q && git add -A && git -c user.name=t -c user.email=t@t commit -q -m c0');
h0 = hash_code_tree(repo, {'src', 'config'});              % config absent: still hashes
assert(numel(h0) == 64);

%% Docs-only commit: same key
fid = fopen(fullfile(repo, 'docs/n.md'), 'w'); fprintf(fid, 'note\n'); fclose(fid);
sh('git add -A && git -c user.name=t -c user.email=t@t commit -q -m docs');
assert(strcmp(hash_code_tree(repo, {'src', 'config'}), h0));

%% Uncommitted code change: still the HEAD key (callers check dirtiness first)
fid = fopen(fullfile(repo, 'src/a.m'), 'w'); fprintf(fid, 'x = 2;\n'); fclose(fid);
assert(strcmp(hash_code_tree(repo, {'src', 'config'}), h0));

%% Committed code change: new key
sh('git add -A && git -c user.name=t -c user.email=t@t commit -q -m code');
assert(~strcmp(hash_code_tree(repo, {'src', 'config'}), h0));

%% No listed directory exists: a fixed key, not an error
assert(numel(hash_code_tree(repo, {'nothing'})) == 64);

%% Not a repository: error
try
    hash_code_tree(tempname(), {'src'}); error('no error');
catch e
    assert(strcmp(e.identifier, 'hash_code_tree:git'));
end
rmdir(repo, 's');
fprintf('test_hash_code_tree: passed\n');
