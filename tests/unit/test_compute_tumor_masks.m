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
p = small_test_params();                              % dx 20 um, r_cell 10 um: 3x3 closing
[cl, en] = compute_tumor_masks(zeros(20), p);
assert(~any(cl(:)) && ~any(en(:)));

%% Solid block: closed = block, enclosed = block, no voids
phi = zeros(20); phi(6:15, 6:15) = 1;
[cl, en] = compute_tumor_masks(phi, p);
assert(isequal(cl, phi > 0) && isequal(en, cl));

%% One-cell packing gap is bridged by the closing (not a void)
phi(10, 10) = 0;
[cl, en] = compute_tumor_masks(phi, p);
assert(cl(10, 10) && isequal(en, cl));

%% Wide hole is a void: enclosed but not closed
phi = zeros(30); phi(6:25, 6:25) = 1; phi(11:20, 11:20) = 0;
[cl, en] = compute_tumor_masks(phi, p);
v = en & ~cl;
assert(nnz(v) > 0 && all(all(v(12:19, 12:19))) && ~any(v(:, 1)));

% dx 10 um: the same physical closing is 5x5 and bridges a 3-pixel (30 um) gap that 3x3 would leave open
q = p; q.domain.dx = 0.01; q.domain.dy = 0.01;
phi = zeros(30); phi(6:25, 6:25) = 1; phi(14:16, 6:25) = 0;
cl = compute_tumor_masks(phi, q);
assert(all(all(cl(14:16, 8:23))));
cl3 = compute_tumor_masks(phi, p);
assert(~any(any(cl3(14:16, 8:23))));

% non-square pixels fail fast
q.domain.dy = 0.02;
try, compute_tumor_masks(phi, q); error('no error'); catch e, assert(strcmp(e.identifier, 'compute_tumor_masks:pixels')); end
