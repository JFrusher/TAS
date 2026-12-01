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

%% Overlapping pair: pushed apart symmetrically to contact, no residual stress
[pos, s] = compute_solid_stress([0.5, 0.5; 0.5 + r, 0.5], [r; r], p);
d1 = norm(pos(2, :) - pos(1, :));
assert(abs(d1 - 2 * r) < 1e-3 * r && all(abs(s) < 1e-9 * p.abm.E_cell));
assert(norm(mean(pos) - [0.5 + r / 2, 0.5]) < 1e-12);

%% Stress readout: E_cell * overlap / contact, symmetric (no relaxation)
q0 = p; q0.abm.n_mech_iter = 0;
[~, s] = compute_solid_stress([0.5, 0.5; 0.5 + r, 0.5], [r; r], q0);
assert(abs(s(1) - p.abm.E_cell * 0.5) < 1e-9 && abs(s(1) - s(2)) < 1e-9);

%% Small gap inside adhesion range: pulled together, no stress
g = 0.5 * p.abm.eps_adh * 2 * r;
[pos, s] = compute_solid_stress([0.5, 0.5; 0.5 + 2 * r + g, 0.5], [r; r], p);
assert(norm(pos(2, :) - pos(1, :)) < 2 * r + g && all(s == 0));

%% Unequal radii: inside neighbour cutoff but beyond adhesion range -> untouched
e = p.abm.eps_adh;
far = [0.5, 0.5; 0.5 + 1.75 * r * (1 + e), 0.5];   % between adhesion edge 1.5r(1+e) and cutoff 2r(1+e)
[pos, s] = compute_solid_stress(far, [r; r / 2], p);
assert(isequal(pos, far) && all(s == 0));

%% Hard core: an 80 % overlap is fully undone within the iterations
[pos, s] = compute_solid_stress([0.5, 0.5; 0.5 + 0.2 * 2 * r, 0.5], [r; r], p);
assert(norm(pos(2, :) - pos(1, :)) > 0.95 * 2 * r);

%% No implosion under strong long-range adhesion (run I setting), dense random cluster
q = p; q.abm.eps_adh = 0.5; q.abm.beta_adh = 0.5; q.abm.n_mech_iter = 200;
set_sim_rng(4);
pos0 = 0.5 + 0.12 * (rand(150, 2) - 0.5);                  % ~150 cells packed far too tightly
[pos, s] = compute_solid_stress(pos0, r * ones(150, 1), q);
[I, J] = find_neighbor_pairs(pos, 3 * r);
d = hypot(pos(I, 1) - pos(J, 1), pos(I, 2) - pos(J, 2));
nn = accumarray([I; J], [d; d], [150, 1], @min, NaN);
assert(median(nn) > 0.65 * 2 * r);   % measured 0.71x contact; run I with linear repulsion: 0.15-0.35x

%% Error: coincident centres
try, compute_solid_stress([0.5, 0.5; 0.5, 0.5], [r; r], p); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'compute_solid_stress:coincident')); end
