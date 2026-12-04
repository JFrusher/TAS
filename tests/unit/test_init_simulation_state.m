%% ========================================================================
% FILE:         tests/unit/test_init_simulation_state.m
% ROLE:         Unit-test every branch and edge case of src/engine/init_simulation_state.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/engine/init_simulation_state.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();

%% Contract of SPEC section 3.2 at t = 0
s = init_simulation_state(p);
sz = [p.domain.Ny, p.domain.Nx];
assert(s.t == 0 && s.step == 0);
assert(isequal(size(s.fields.c), sz) && isequal(size(s.fields.v), sz) && isequal(size(s.fields.sigma), sz));
assert(all(s.fields.v(:) == 0) && all(s.fields.sigma(:) == 0));
f = exp(-p.pde.k_reg * p.time.dt_bio);                                      % one dt of co-option decay at init
occ = project_cells_to_grid(s.cells, p).phi_total > 0;
assert(all(abs(s.fields.host_bed(occ) - f) < 1e-12) && all(s.fields.host_bed(~occ) == 1));
assert(min(s.fields.c(:)) >= 0 && max(s.fields.c(:)) <= 1);
assert(size(s.cells.pos, 1) > 0 && isfield(s.vessels, 'nodes') && isfield(s.vessels, 'edges'));
assert(isequal(s.counts, struct('born', 0, 'died', 0, 'removed', 0)));
