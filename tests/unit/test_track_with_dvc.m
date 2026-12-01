%% ========================================================================
% FILE:         tests/unit/test_track_with_dvc.m
% ROLE:         Unit-test every branch and edge case of src/sweeps/track_with_dvc.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/track_with_dvc.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

tmp = tempname(); mkdir(tmp);

%% Inside a Git + DVC repo: pointer created, data git-ignored
assert(system(sprintf('cd "%s" && git init -q && dvc init -q', tmp)) == 0, 'needs git and dvc on PATH');
f = fullfile(tmp, 'x.mat'); x = 1:5; save(f, 'x');
ptr = track_with_dvc(f);
assert(strcmp(ptr, [f '.dvc']) && exist(ptr, 'file') == 2);
assert(~isempty(regexp(fileread(ptr), 'md5: [0-9a-f]{32}', 'once')));
assert(~isempty(strfind(fileread(fullfile(tmp, '.gitignore')), '/x.mat')));

%% Outside any DVC repo: error, not a silent skip
out = tempname(); mkdir(out); g = fullfile(out, 'y.mat'); save(g, 'x');
try, track_with_dvc(g); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'track_with_dvc:failed')); end
rmdir(tmp, 's'); rmdir(out, 's');
