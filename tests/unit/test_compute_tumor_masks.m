%% ========================================================================
% FILE:         tests/unit/test_compute_tumor_masks.m
% ROLE:         Unit-test every branch and edge case of src/abm/compute_tumor_masks.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/compute_tumor_masks.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

%% Empty grid: nothing closed, nothing enclosed
[cl, en] = compute_tumor_masks(zeros(20));
assert(~any(cl(:)) && ~any(en(:)));

%% Solid block: closed = block, enclosed = block, no voids
phi = zeros(20); phi(6:15, 6:15) = 1;
[cl, en] = compute_tumor_masks(phi);
assert(isequal(cl, phi > 0) && isequal(en, cl));

%% One-cell packing gap is bridged by the closing (not a void)
phi(10, 10) = 0;
[cl, en] = compute_tumor_masks(phi);
assert(cl(10, 10) && isequal(en, cl));

%% Wide hole is a void: enclosed but not closed
phi = zeros(30); phi(6:25, 6:25) = 1; phi(11:20, 11:20) = 0;
[cl, en] = compute_tumor_masks(phi);
v = en & ~cl;
assert(nnz(v) > 0 && all(all(v(12:19, 12:19))) && ~any(v(:, 1)));
