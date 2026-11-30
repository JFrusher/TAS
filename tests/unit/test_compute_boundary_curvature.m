%% ========================================================================
% FILE:         tests/unit/test_compute_boundary_curvature.m
% ROLE:         Unit-test every branch and edge case of src/pde/compute_boundary_curvature.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/compute_boundary_curvature.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
p.domain.dx = 0.01; p.domain.dy = 0.01; p.domain.Nx = 100; p.domain.Ny = 100;
p.pde.curv_smooth = 0.03;                                 % 3 dx, as the default at dx = 20 um
[X, Y] = meshgrid(((1:100) - 0.5) * 0.01);
th = atan2(Y - 0.5, X - 0.5); r = hypot(X - 0.5, Y - 0.5);
outer_band = @(m) ~m & conv2(double(m), ones(3), 'same') > 0;   % where the boundary pressure is used

%% Disk of radius R: kappa = 1/R within 6 %, staircase noise (10-90 % spread) within +-20 %
R = 0.3; inside = r < R;
k = compute_boundary_curvature(inside, p); b = outer_band(inside);
assert(abs(median(k(b)) * R - 1) < 0.06);
assert((prctile(k(b), 90) - prctile(k(b), 10)) / 2 * R < 0.20);   % measured 0.18 here; 0.09 at dx 20 um, R 0.4 mm

%% Mode l = 5 (delta = 10 um): curvature amplitude kept 55-90 % of delta (l^2 - 1)/R^2 (smoothing damps it)
d = 0.01; inside = r < R + d * cos(5 * th);
k = compute_boundary_curvature(inside, p); b = outer_band(inside);
kept = 2 * mean((k(b) - 1 / R) .* cos(5 * th(b))) / (d * 24 / R^2);
assert(kept > 0.55 && kept < 0.9);

%% Straight edge (half plane): kappa ~ 0 away from the domain ends
inside = X < 0.5;
k = compute_boundary_curvature(inside, p); b = outer_band(inside) & Y > 0.2 & Y < 0.8;
assert(max(abs(k(b))) < 0.05);

%% Flat interior and exterior: exactly 0 (no normal defined)
inside = r < R;
k = compute_boundary_curvature(inside, p);
assert(k(50, 50) == 0 && k(2, 2) == 0);
