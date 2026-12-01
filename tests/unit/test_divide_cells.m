%% ========================================================================
% FILE:         tests/unit/test_divide_cells.m
% ROLE:         Unit-test every branch and edge case of src/abm/divide_cells.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/divide_cells.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
a = p.abm;
cells.pos = [0.3, 0.3; 0.6, 0.6; 0.4, 0.7];
cells.state = uint8([1; 1; 2]);
cells.age = [a.T_cycle; 1; a.T_cycle];
cells.hyp_time = zeros(3, 1);
cells.radius = a.r_cell * ones(3, 1);
cells.sigma = [7; 0; 0];

%% Only ready proliferative cells divide; daughters r_cell apart around old centre
set_sim_rng(3);
o = divide_cells(cells, p);
assert(size(o.pos, 1) == 4);
assert(abs(norm(o.pos(4, :) - o.pos(1, :)) - a.r_cell) < 1e-12);
assert(norm((o.pos(4, :) + o.pos(1, :)) / 2 - [0.3, 0.3]) < 1e-12);
assert(o.age(1) == 0 && o.age(4) == 0 && o.state(4) == 1 && o.sigma(4) == 7);
assert(isequal(o.pos(2:3, :), cells.pos(2:3, :)) && o.age(3) == a.T_cycle);
fn = fieldnames(o);
for k = 1:numel(fn), assert(size(o.(fn{k}), 1) == 4); end

%% Nothing ready: unchanged
cells.age(1) = 0;
assert(isequal(divide_cells(cells, p), cells));
