%% ========================================================================
% FILE:         tests/unit/test_init_tumor_spheroid.m
% ROLE:         Unit-test every branch and edge case of src/abm/init_tumor_spheroid.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/init_tumor_spheroid.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = default_params();

%% Cluster fits in R0 around the centre, touching but not overlapping
set_sim_rng(1);
c = init_tumor_spheroid(p);
N = size(c.pos, 1);
assert(N >= 150 && N <= 250);                                    % SPEC: ~150-200 cells
r = sqrt(sum((c.pos - [p.domain.Lx, p.domain.Ly] / 2).^2, 2));
assert(max(r) <= p.abm.R0 + 1e-12);
[I, J] = find_neighbor_pairs(c.pos, 3 * p.abm.r_cell);
assert(min(sqrt(sum((c.pos(I, :) - c.pos(J, :)).^2, 2))) >= 2 * p.abm.r_cell - 1e-12);

%% Fields, types and ranges
assert(isa(c.state, 'uint8') && all(c.state == 1));
assert(all(c.age >= 0 & c.age < p.abm.T_cycle));
assert(all(c.hyp_time == 0) && all(c.sigma == 0) && all(c.radius == p.abm.r_cell));
assert(isequal(size(c.age), [N 1]));
