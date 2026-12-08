%% ========================================================================
% FILE:         tests/science/test_vessel_radius_supply.m
% ROLE:         Check that O2 delivery from a vessel line scales with lumen radius as the 1D line-source solution predicts.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721. DOI: 10.1007/s00285-008-0213-z
%                | Used for: Eq. (5) source 2*pi*R*P(C_b - C), i.e. transfer proportional to radius
%   - [Krogh1919] Krogh (1919). J Physiol 52(6):409-415. DOI: 10.1113/jphysiol.1919.sp001839
%                | Used for: diffusion with uniform uptake around a single supplying vessel
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/step_oxygen_pde.m, src/vasculature/compute_vessel_source_map.m (weight r_eff/r0)
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   tests/science/test_krogh_diffusion_limit.m
%   - Verification Test: (this file)
%
% ASSUMPTIONS:  A vessel column of weight w in tissue with uniform uptake k, Neumann edges far away (L = sqrt(D/k)
%               = 95 um << 4 mm). Continuum: c = c0 exp(-|x|/L), and the line source P w dx (c_b - c0) balances the
%               diffusive flux 2 D c0 / L, so delivery S(w) = c_b (P w dx)(2D/L) / (P w dx + 2D/L).
%               Transfer-limited (P w dx << 2D/L): S ~ w, Owen's radius scaling. At the default P_c the transfer is
%               partly diffusion-limited, so a 4 um sprout delivers about 0.6x, not 0.4x, a 10 um parent.
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'));
p = default_params();
Nx = p.domain.Nx; Ny = 3; dx = p.domain.dx; mid = Nx / 2;
g.phi_total = ones(Ny, Nx); g.phi_viable = g.phi_total; g.phi_hyp = zeros(Ny, Nx); g.sigma = zeros(Ny, Nx);
k = p.pde.k_uptake_c; D = p.pde.D_c; G = 2 * D / sqrt(D / k);              % diffusive conductance 2D/L [mm/h]
exact = @(w, P) p.pde.c_blood * (P * w * dx) * G / (P * w * dx + G);

Ps = [p.pde.P_c, 10]; ws = [0.4, 1]; S = zeros(2, 2);        % default P_c; transfer-limited P_c
for i = 1:2
    q = p; q.pde.P_c = Ps(i);
    for j = 1:2
        vmap = zeros(Ny, Nx); vmap(:, mid) = ws(j);
        c = step_oxygen_pde(g, vmap, zeros(Ny, Nx), q);
        S(i, j) = Ps(i) * ws(j) * dx * (p.pde.c_blood - mean(c(:, mid)));
    end
    r_num = S(i, 1) / S(i, 2); r_ex = exact(0.4, Ps(i)) / exact(1, Ps(i));
    fprintf('P_c = %g /h: delivery ratio 4 um / 10 um = %.3f (line-source theory %.3f)\n', Ps(i), r_num, r_ex);
    assert(abs(r_num - r_ex) < 0.03 * r_ex);
    assert(abs(S(i, 2) - exact(1, Ps(i))) < 0.1 * exact(1, Ps(i)));
end
assert(abs(S(2, 1) / S(2, 2) - 0.4) < 0.01);                    % Owen's 2*pi*R scaling in the transfer-limited limit
fprintf('test_vessel_radius_supply: passed\n');
