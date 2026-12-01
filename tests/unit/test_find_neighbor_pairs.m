%% ========================================================================
% FILE:         tests/unit/test_find_neighbor_pairs.m
% ROLE:         Unit-test every branch and edge case of src/abm/find_neighbor_pairs.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/find_neighbor_pairs.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

%% Matches brute force on a random cloud
set_sim_rng(7);
pos = rand(400, 2) * 0.5;
h = 0.03;
[I, J] = find_neighbor_pairs(pos, h);
D = sqrt((pos(:, 1) - pos(:, 1)').^2 + (pos(:, 2) - pos(:, 2)').^2);
[bi, bj] = find(triu(D < h, 1));
assert(all(I < J));
assert(isequal(sortrows([I, J]), sortrows([bi, bj])));

%% Single cell and far-apart cells give no pairs
[I, J] = find_neighbor_pairs([0.1, 0.1], h);           assert(isempty(I) && isempty(J));
[I, J] = find_neighbor_pairs([0.1, 0.1; 0.5, 0.5], h); assert(isempty(I) && isempty(J));
