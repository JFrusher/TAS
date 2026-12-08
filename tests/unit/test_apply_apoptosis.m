%% ========================================================================
% FILE:         tests/unit/test_apply_apoptosis.m
% ROLE:         Unit-test every branch of src/abm/apply_apoptosis.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/apply_apoptosis.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   tests/science/test_apoptosis_decay.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params();
cells.state = uint8([1; 2; 3; 1]); cells.age = (1:4)'; cells.hyp_time = zeros(4, 1);

p.abm.k_apo = 0;
rng(5, 'twister'); o = apply_apoptosis(cells, p); r = rand();
rng(5, 'twister'); assert(isequal(o, cells) && r == rand());      % off: unchanged, no random draw

p.abm.k_apo = 1e6;                                                % certain death in one step
o = apply_apoptosis(cells, p);
assert(all(o.state == 3) && isequal(o.age, cells.age) && isequal(o.hyp_time, cells.hyp_time));
assert(p.abm.k_apo > 0 && default_params().abm.k_apo > 0);       % on by default
