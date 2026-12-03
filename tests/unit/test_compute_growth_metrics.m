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
s.counts = struct('born', 5, 'died', 3, 'removed', 2);
s.cells.pos = [0.11, 0.11; 0.115, 0.115; 0.31, 0.31; 0.51, 0.51];
s.cells.state = uint8([1; 2; 2; 3]);
s.cells.radius = 0.01 * ones(4, 1);
s.cells.sigma = zeros(4, 1);
s.fields.c = 0.5 * ones(d.Ny, d.Nx);
s.vessels = init_host_vessels(p);
s.fields.c(floor(0.31 / d.dy) + 1, floor(0.31 / d.dx) + 1) = 0.01;   % live hypoxic cell 3 below c_nec
s.fields.c(floor(0.51 / d.dy) + 1, floor(0.51 / d.dx) + 1) = 0.01;   % necrotic cell 4: not counted
m = compute_growth_metrics(s, p);
assert(m.t == 7 && m.N_prolif == 1 && m.N_hyp == 2 && m.N_nec == 1);
assert(abs(m.R_eff - sqrt(3 * d.dx * d.dy / pi)) < 1e-12);
assert(abs(m.hypoxic_fraction - 2 / 3) < 1e-12);
assert(m.N_anoxic == 1);
assert(m.n_born == 5 && m.n_died == 3 && m.n_removed == 2);       % counts passed through from the state
assert(m.N_shed == 2);                                            % three one-pixel bodies: two cells sit outside the first
assert(isequal(size(m.edge_modes), [1 12]));
assert(abs(m.A_enclosed - 3 * d.dx * d.dy) < 1e-12 && abs(m.A_closed - m.A_enclosed) < 1e-12);

%% Hollow ring reports its enclosed (outer) size, not the occupied area
[X, Y] = meshgrid(((1:d.Nx) - 0.5) * d.dx);
rr = hypot(X - 0.5, Y - 0.5);
ring = rr > 0.2 & rr < 0.3;
s2.t = 0; s2.counts = s.counts; s2.cells.pos = [X(ring), Y(ring)];
s2.cells.state = ones(nnz(ring), 1, 'uint8'); s2.cells.radius = 0.01 * ones(nnz(ring), 1);
s2.cells.sigma = zeros(nnz(ring), 1); s2.fields.c = ones(d.Ny, d.Nx); s2.vessels = init_host_vessels(p);
m = compute_growth_metrics(s2, p);
assert(m.A_enclosed - m.A_closed > 0.9 * pi * 0.2^2 && m.N_anoxic == 0);   % the ring's hole is enclosed void
assert(abs(m.R_eff - sqrt(nnz(rr < 0.3) * d.dx^2 / pi)) < 2 * d.dx);
assert(m.N_shed == 0 && max(m.edge_modes) < 0.05);              % one round body: nothing shed, no edge modes

%% Edge case: no viable cells gives hypoxic_fraction 0, not NaN
s.cells.state(:) = 3;
m = compute_growth_metrics(s, p);
assert(m.hypoxic_fraction == 0);

% vessel counts: parents are not sprouts; a sprout counts as perfused only above the numerical floor
assert(m.N_sprout_segments == 0 && m.N_perfused_sprout_segments == 0);
s.vessels = add_vessel_segment(add_vessel_segment(s.vessels, 3, [0.2 0.06], 0.004), 2 * p.domain.Ny + 1, [0.3 0.06], 0.004);
s.vessels.edges.Q(:) = 0; s.vessels.edges.Q(end - 1) = 1e-5; s.vessels.edges.Q(end) = 1e-19;
m = compute_growth_metrics(s, p);
assert(m.N_sprout_segments == 2 && m.N_perfused_sprout_segments == 1);
