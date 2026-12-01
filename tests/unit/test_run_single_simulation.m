%% ========================================================================
% FILE:         tests/unit/test_run_single_simulation.m
% ROLE:         Unit-test every branch and edge case of src/engine/run_single_simulation.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/engine/run_single_simulation.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();

%% History sampled at t = 0 and every save_interval up to t_end
[s, h] = run_single_simulation(p);
assert(s.t == p.time.t_end);
assert(isequal([h.t], 0:p.time.save_interval:p.time.t_end));
