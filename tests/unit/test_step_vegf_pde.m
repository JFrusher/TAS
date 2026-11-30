%% ========================================================================
% FILE:         tests/unit/test_step_vegf_pde.m
% ROLE:         Unit-test every branch and edge case of src/pde/step_vegf_pde.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/step_vegf_pde.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
Z = zeros(p.domain.Ny, p.domain.Nx);
g.phi_total = Z; g.phi_viable = Z; g.phi_hyp = Z; g.sigma = Z;
dt = p.time.dt_pde;

%% Uniform field, decay only: v1 = v0 / (1 + lambda dt) (backward Euler)
v = step_vegf_pde(ones(size(Z)), ones(size(Z)), g, Z, p);
assert(max(abs(v(:) - 1 / (1 + p.pde.lambda_v * dt))) < 1e-12);

%% Vessel uptake adds to decay
vm = Z; vm(:) = 1;
v = step_vegf_pde(ones(size(Z)), ones(size(Z)), g, vm, p);
assert(max(abs(v(:) - 1 / (1 + (p.pde.lambda_v + p.pde.k_uptake_v) * dt))) < 1e-12);

%% Secretion ramp: zero above c_hyp, full below c_nec, linear between
gh = g; gh.phi_hyp(:) = 1;
k = p.pde.k_sec_v * dt / (1 + p.pde.lambda_v * dt);
v = step_vegf_pde(Z, Z + p.abm.c_hyp + 0.1, gh, Z, p);  assert(max(abs(v(:))) == 0);
v = step_vegf_pde(Z, Z, gh, Z, p);                      assert(max(abs(v(:) - k)) < 1e-12);
cm = (p.abm.c_hyp + p.abm.c_nec) / 2;
v = step_vegf_pde(Z, Z + cm, gh, Z, p);                 assert(max(abs(v(:) - k / 2)) < 1e-12);

%% Error: non-finite input
vn = Z; vn(2, 2) = NaN;
try, step_vegf_pde(vn, Z, g, Z, p); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'step_vegf_pde:bounds')); end
