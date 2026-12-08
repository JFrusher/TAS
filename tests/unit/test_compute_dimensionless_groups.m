%% ========================================================================
% FILE:         tests/unit/test_compute_dimensionless_groups.m
% ROLE:         Unit-test src/metrics/compute_dimensionless_groups.m against hand values and its error path.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/metrics/compute_dimensionless_groups.m, config/default_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   tests/science/test_group_unit_invariance.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'));
p = default_params();
p.vasc.p_sprout = 0.02;
g = compute_dimensionless_groups(p);
assert(abs(g.Da_O2 - 800 / 7.2) < 1e-9);                          % k L0^2 / D_c with L0 = 1 mm
assert(abs(g.Pi_VEGF - (0.02 / 1e-2) * (1 / log(2)) * 24) < 1e-9);  % 2/h * 1.4427 * 24 h = 69.2
assert(abs(g.Pi_sigma - 6.0e3 / 3.3e3) < 1e-12);
assert(abs(g.ell_O2 - sqrt(7.2 / 800)) < 1e-12 && abs(g.ell_V - sqrt(0.036 / log(2))) < 1e-12);
p.vasc.p_sprout = 0;
assert(compute_dimensionless_groups(p).Pi_VEGF == 0);             % angiogenesis off
p.vasc.K_v = 0;
try
    compute_dimensionless_groups(p); error('no error');
catch e
    assert(strcmp(e.identifier, 'compute_dimensionless_groups:nonpositive'));
end
