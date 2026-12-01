%% ========================================================================
% FILE:         tests/unit/test_lyse_necrotic_cells.m
% ROLE:         Unit-test every branch and edge case of src/abm/lyse_necrotic_cells.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/lyse_necrotic_cells.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
a = p.abm;
cells.pos = [0.1, 0.1; 0.2, 0.2; 0.3, 0.3];
cells.state = uint8([3; 1; 3]);
cells.age = zeros(3, 1); cells.hyp_time = zeros(3, 1); cells.sigma = zeros(3, 1);
cells.radius = [a.r_cell; a.r_cell; a.r_min_frac * a.r_cell * 1.0001];

%% Necrotic area decays at k_lys; live cells untouched; tiny necrotic cell removed
[o, lost] = lyse_necrotic_cells(cells, p);
assert(size(o.pos, 1) == 2 && isequal(o.pos, cells.pos(1:2, :)));
assert(abs(o.radius(1)^2 / a.r_cell^2 - exp(-a.k_lys * p.time.dt_bio)) < 1e-12);
assert(o.radius(2) == a.r_cell);

%% Lost area: shrinkage for survivors, full remaining area for removed cells
assert(isequal(lost.pos, cells.pos([1 3], :)));
assert(abs(lost.area(1) - pi * (a.r_cell^2 - o.radius(1)^2)) < 1e-15);
assert(abs(lost.area(2) - pi * cells.radius(3)^2) < 1e-15);

%% No necrotic cells: nothing lost
cells.state(:) = 1;
[o, lost] = lyse_necrotic_cells(cells, p);
assert(isequal(o, cells) && isempty(lost.area));
