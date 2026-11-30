%% ========================================================================
% FILE:         tests/unit/test_solve_tissue_pressure.m
% ROLE:         Unit-test every branch and edge case of src/pde/solve_tissue_pressure.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/solve_tissue_pressure.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
dx = p.domain.dx;
[X, Y] = meshgrid(((1:p.domain.Nx) - 0.5) * dx);
r = hypot(X - 0.5, Y - 0.5);
inside = r < 0.3;

%% Uniform sink in a disk matches P = q (r^2 - R^2) / 4
q = 1e-3 * double(inside);
P = solve_tissue_pressure(q, inside, zeros(size(q)), p);
Reff = sqrt(nnz(inside) / pi) * dx + dx / 2;       % staircase radius to the first P = 0 cells
Pa = 1e-3 * (r.^2 - Reff^2) / 4;
in = r < 0.2;
assert(max(abs(P(in) - Pa(in))) < 0.03 * max(abs(Pa(in))));
assert(all(P(~inside) == 0) && all(P(inside) < 0));

%% Discrete conservation: inflow across the boundary equals the total sink
L = build_neumann_laplacian(p.domain.Ny, p.domain.Nx, dx);
LP = reshape(L * P(:), size(P));
assert(abs(sum(LP(inside)) - sum(q(:))) < 1e-12 * sum(q(:)));
assert(abs(sum(LP(~inside)) + sum(q(:))) < 1e-12 * sum(q(:)));

%% Prescribed outside pressure: a constant c shifts P by exactly c (gradient unchanged)
P2 = solve_tissue_pressure(q, inside, 0.7 * ones(size(q)), p);
assert(max(abs(P2(inside) - P(inside) - 0.7)) < 1e-12 && all(P2(~inside) == 0.7));

%% Errors: sink outside the mask; mask touching the domain edge
try, solve_tissue_pressure(double(~inside), inside, zeros(size(q)), p); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'solve_tissue_pressure:sinkOutside')); end
edge = inside; edge(1, 25) = true;
try, solve_tissue_pressure(zeros(size(q)), edge, zeros(size(q)), p); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'solve_tissue_pressure:edge')); end
