%% ========================================================================
% FILE:         tests/unit/test_step_oxygen_pde.m
% ROLE:         Unit-test every branch and edge case of src/pde/step_oxygen_pde.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/step_oxygen_pde.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
Z = zeros(p.domain.Ny, p.domain.Nx);
g.phi_total = Z; g.phi_viable = Z; g.phi_hyp = Z; g.sigma = Z;

%% No sink: oxygen equals c_blood everywhere
p0 = p; p0.pde.lambda_c_host = 0;
c = step_oxygen_pde(g, Z, double(g.phi_total == 0), p0);
assert(max(abs(c(:) - p.pde.c_blood)) < 1e-10);

%% Host tissue only: c = P_host / (P_host + lambda_host) uniformly
c = step_oxygen_pde(g, Z, double(g.phi_total == 0), p);
assert(max(abs(c(:) - p.pde.P_host / (p.pde.P_host + p.pde.lambda_c_host))) < 1e-10);

%% Viable tumor patch depresses oxygen and vessels raise it
gt = g; gt.phi_total(20:30, 20:30) = 1; gt.phi_viable(20:30, 20:30) = 1;
v = Z; v(:, 5) = 1;
c = step_oxygen_pde(gt, v, double(gt.phi_total == 0), p);
chost = p.pde.P_host / (p.pde.P_host + p.pde.lambda_c_host);
assert(c(25, 25) < 0.5 * chost && c(25, 5) > chost && min(c(:)) >= 0);
assert(c(25, 25) == min(c(:)));                         % sink centre is the minimum

%% Error: no source anywhere (fully occluded, no vessels)
gf = g; gf.phi_total(:) = 1;
try, step_oxygen_pde(gf, Z, double(gf.phi_total == 0), p); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'step_oxygen_pde:noSource')); end

%% Error: non-finite result trips the bounds guard
gn = g; gn.phi_viable(3, 3) = NaN;
try, step_oxygen_pde(gn, Z, double(gn.phi_total == 0), p); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'step_oxygen_pde:bounds')); end
