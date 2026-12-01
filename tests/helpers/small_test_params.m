function p = small_test_params()
%% ========================================================================
% FILE:         tests/helpers/small_test_params.m
% ROLE:         Return default_params shrunk to a 1 mm domain so unit tests run in seconds.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — test fixture
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m
%   - Downstream Callers:tests/unit/*.m, tests/science/test_seed_determinism.m
%   - Coupled Modules:   none
%   - Verification Test: n/a (fixture)
%
% INPUTS:       none
% OUTPUTS:      p — params with Lx = Ly = 1 mm, parent vessels at 0.1 / 0.9 mm, R0 = 0.06 mm
% ASSUMPTIONS:  Physics constants unchanged; only geometry and horizon shrink.
% ========================================================================
p = default_params();
p.domain.Lx = 1.0;
p.domain.Ly = 1.0;
p.domain.Nx = round(p.domain.Lx / p.domain.dx);
p.domain.Ny = round(p.domain.Ly / p.domain.dy);
p.vasc.x_parent = [0.1, 0.9];
p.abm.R0 = 0.06;
p.time.t_end = 2;
p.time.save_interval = 1;
p.time.snapshot_interval = 1;
end
