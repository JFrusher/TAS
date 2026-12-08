%% ========================================================================
% FILE:         tests/science/test_group_unit_invariance.m
% ROLE:         Check the dimensionless groups are unchanged when every parameter is rescaled to new length,
%               time and stress units (a dimensional-consistency check of compute_dimensionless_groups).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — Buckingham-Pi consistency check
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/metrics/compute_dimensionless_groups.m, config/default_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   tests/unit/test_compute_dimensionless_groups.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'));
p = default_params(); p.vasc.p_sprout = 0.02;
Lf = 1e3; Tf = 1 / 3600; Sf = 1e-3;          % mm -> um, h -> s, Pa -> kPa
q = p;
q.metrics.L0 = p.metrics.L0 * Lf;
q.pde.D_c = p.pde.D_c * Lf^2 / Tf;  q.pde.D_v = p.pde.D_v * Lf^2 / Tf;
q.pde.k_uptake_c = p.pde.k_uptake_c / Tf;  q.pde.k_sec_v = p.pde.k_sec_v / Tf;  q.pde.lambda_v = p.pde.lambda_v / Tf;
q.vasc.p_sprout = p.vasc.p_sprout / Tf;  q.abm.T_cycle = p.abm.T_cycle * Tf;
q.abm.sigma_arrest = p.abm.sigma_arrest * Sf;  q.vasc.sigma_collapse = p.vasc.sigma_collapse * Sf;
a = compute_dimensionless_groups(p); b = compute_dimensionless_groups(q);
for f = {'Da_O2', 'Pi_VEGF', 'Pi_sigma'}
    assert(abs(a.(f{1}) - b.(f{1})) < 1e-9 * abs(a.(f{1})), '%s changed under rescaling', f{1});
end
assert(abs(b.ell_O2 - Lf * a.ell_O2) < 1e-9 * b.ell_O2 && abs(b.ell_V - Lf * a.ell_V) < 1e-9 * b.ell_V);   % lengths scale
fprintf('Groups invariant under (mm, h, Pa) -> (um, s, kPa): Da_O2 %.1f, Pi_VEGF %.1f, Pi_sigma %.2f\n', a.Da_O2, a.Pi_VEGF, a.Pi_sigma);
