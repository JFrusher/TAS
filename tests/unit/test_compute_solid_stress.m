%% ========================================================================
% FILE:         tests/unit/test_compute_solid_stress.m
% ROLE:         Unit-test every branch and edge case of src/abm/compute_solid_stress.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/compute_solid_stress.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
r = p.abm.r_cell;

%% Overlapping pair: pushed apart, symmetric, positive stress
[pos, s] = compute_solid_stress([0.5, 0.5; 0.5 + r, 0.5], [r; r], p);
d0 = r; d1 = norm(pos(2, :) - pos(1, :));
assert(d1 > d0 && d1 <= 2 * r + 1e-12);
assert(norm(mean(pos) - [0.5 + r / 2, 0.5]) < 1e-12);
assert(s(1) > 0 && abs(s(1) - s(2)) < 1e-9);
assert(abs(s(1) - p.abm.E_cell * (2 * r - d1) / (2 * r)) < 1e-9);

%% Small gap inside adhesion range: pulled together, no stress
g = 0.5 * p.abm.eps_adh * 2 * r;
[pos, s] = compute_solid_stress([0.5, 0.5; 0.5 + 2 * r + g, 0.5], [r; r], p);
assert(norm(pos(2, :) - pos(1, :)) < 2 * r + g && all(s == 0));

%% Unequal radii: inside neighbour cutoff but beyond adhesion range -> untouched
e = p.abm.eps_adh;
far = [0.5, 0.5; 0.5 + 1.75 * r * (1 + e), 0.5];   % between adhesion edge 1.5r(1+e) and cutoff 2r(1+e)
[pos, s] = compute_solid_stress(far, [r; r / 2], p);
assert(isequal(pos, far) && all(s == 0));

%% Error: coincident centres
try, compute_solid_stress([0.5, 0.5; 0.5, 0.5], [r; r], p); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'compute_solid_stress:coincident')); end
