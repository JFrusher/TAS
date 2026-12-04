%% ========================================================================
% FILE:         tests/unit/test_compute_open_cavity_area.m
% ROLE:         Unit test: open-cavity area of a solid disc, a sealed ring and a C-shaped ring.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/metrics/compute_open_cavity_area.m, src/abm/compute_tumor_masks.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); dx = p.domain.dx;
[X, Y] = meshgrid(((1:p.domain.Nx) - 0.5) * dx); r = hypot(X - 0.5, Y - 0.5);
shapes = {double(r < 0.3), double(r > 0.12 & r < 0.3), double(r > 0.12 & r < 0.3 & ~(abs(Y - 0.5) < 0.05 & X > 0.5))};
a = zeros(1, 3);
for k = 1:3, [cl, en] = compute_tumor_masks(shapes{k}, p); a(k) = compute_open_cavity_area(cl, en, p); end
assert(a(1) == 0);                                                    % solid disc: no cavity
assert(a(2) == 0);                                                    % sealed ring: the hole is enclosed, not open
c = shapes{3}; a = a(3);                                              % C-shape: a 100 um slot opens the hole
cav = nnz(r <= 0.12 | (r < 0.3 & abs(Y - 0.5) < 0.05 & X > 0.5)) * dx^2;   % hole plus slot (measured 0.0612 vs 0.0632 mm^2)
assert(abs(a / cav - 1) < 0.1);
q = p; q.metrics.envelope_radius = 0.02;                              % envelope too tight to bridge the slot
[cl, en] = compute_tumor_masks(c, q);
assert(compute_open_cavity_area(cl, en, q) == 0);
