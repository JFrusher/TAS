%% ========================================================================
% FILE:         tests/unit/test_compute_growth_metrics.m
% ROLE:         Unit-test every branch and edge case of src/metrics/compute_growth_metrics.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/metrics/compute_growth_metrics.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
d = p.domain;

%% Counts by state, footprint radius from occupied grid cells
s.t = 7;
s.cells.pos = [0.11, 0.11; 0.115, 0.115; 0.31, 0.31; 0.51, 0.51];
s.cells.state = uint8([1; 2; 2; 3]);
s.cells.radius = 0.01 * ones(4, 1);
s.cells.sigma = zeros(4, 1);
m = compute_growth_metrics(s, p);
assert(m.t == 7 && m.N_prolif == 1 && m.N_hyp == 2 && m.N_nec == 1);
assert(abs(m.R_eff - sqrt(3 * d.dx * d.dy / pi)) < 1e-12);
assert(abs(m.hypoxic_fraction - 2 / 3) < 1e-12);

%% Hollow ring reports its enclosed (outer) size, not the occupied area
[X, Y] = meshgrid(((1:d.Nx) - 0.5) * d.dx);
rr = hypot(X - 0.5, Y - 0.5);
ring = rr > 0.2 & rr < 0.3;
s2.t = 0; s2.cells.pos = [X(ring), Y(ring)];
s2.cells.state = ones(nnz(ring), 1, 'uint8'); s2.cells.radius = 0.01 * ones(nnz(ring), 1);
s2.cells.sigma = zeros(nnz(ring), 1);
m = compute_growth_metrics(s2, p);
assert(abs(m.R_eff - sqrt(nnz(rr < 0.3) * d.dx^2 / pi)) < 2 * d.dx);

%% Edge case: no viable cells gives hypoxic_fraction 0, not NaN
s.cells.state(:) = 3;
m = compute_growth_metrics(s, p);
assert(m.hypoxic_fraction == 0);
