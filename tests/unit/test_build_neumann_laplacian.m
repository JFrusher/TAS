%% ========================================================================
% FILE:         tests/unit/test_build_neumann_laplacian.m
% ROLE:         Unit-test every branch and edge case of src/pde/build_neumann_laplacian.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/build_neumann_laplacian.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

%% Symmetric with zero column sums (exact conservation)
L = build_neumann_laplacian(4, 5, 0.1);
assert(isequal(size(L), [20 20]));
assert(norm(L - L', 1) == 0);
assert(max(abs(sum(L, 1))) < 1e-10);

%% Interior and wall stencils
L = full(build_neumann_laplacian(3, 3, 1));
assert(L(5, 5) == -4);                         % centre: 4 faces
assert(L(1, 1) == -2);                         % corner: 2 wall faces dropped
assert(L(2, 2) == -3);                         % edge: 1 wall face dropped
assert(L(5, 2) == 1 && L(5, 4) == 1 && L(5, 6) == 1 && L(5, 8) == 1);

%% Constants are in the null space; scaling by 1/dx^2
assert(max(abs(build_neumann_laplacian(6, 7, 0.02) * ones(42, 1))) < 1e-8);
L1 = build_neumann_laplacian(3, 3, 1); L2 = build_neumann_laplacian(3, 3, 0.5);
assert(norm(L2 - 4 * L1, 1) < 1e-12);
