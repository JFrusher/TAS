%% ========================================================================
% FILE:         tests/unit/test_set_sim_rng.m
% ROLE:         Unit-test every branch and edge case of src/engine/set_sim_rng.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/engine/set_sim_rng.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

%% Same seed, same stream; different seed, different stream
set_sim_rng(uint32(5)); a = rand(1, 5);
set_sim_rng(uint32(5)); b = rand(1, 5);
set_sim_rng(uint32(6)); c = rand(1, 5);
assert(isequal(a, b) && ~isequal(a, c));
