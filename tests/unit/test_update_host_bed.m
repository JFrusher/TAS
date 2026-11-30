%% ========================================================================
% FILE:         tests/unit/test_update_host_bed.m
% ROLE:         Unit-test every branch and edge case of src/vasculature/update_host_bed.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/update_host_bed.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

%% Occupied cells lose host bed; empty cells keep their current value
hb = [1 1 0; 1 1 1];
g.phi_total = [0.8 0 0; 0 0 1.5];
assert(isequal(update_host_bed(hb, g), [0 1 0; 1 1 0]));

%% Irreversible: a regressed cell stays 0 after the tumor cell leaves
g.phi_total(:) = 0;
assert(isequal(update_host_bed([0 1 0; 1 1 0], g), [0 1 0; 1 1 0]));
