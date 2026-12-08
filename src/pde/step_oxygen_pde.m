function c = step_oxygen_pde(grid, vessel_map, host_bed, params)
%% ========================================================================
% FILE:         src/pde/step_oxygen_pde.m
% ROLE:         Solve the quasi-steady oxygen reaction-diffusion field for the current cell layout.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Grote1977] Grote et al. (1977). Pflugers Arch 372(1):37-42.
%                DOI: 10.1007/BF00582204 | Used for: D_c
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721.
%                DOI: 10.1007/s00285-008-0213-z | Used for: quasi-steady O2 with vessel source P(c_b - c)
%   - [Holash1999] Holash et al. (1999). Science 284(5422):1994-1998.
%                DOI: 10.1126/science.284.5422.1994 | Used for: no host bed inside the tumor
%   - [Krogh1919] Krogh (1919). J Physiol 52(6):409-415.
%                DOI: 10.1113/jphysiol.1919.sp001839 | Used for: diffusion-consumption supply limit
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/project_cells_to_grid.m (grid), src/vasculature/compute_vessel_source_map.m,
%                        src/vasculature/update_host_bed.m (host_bed),
%                        src/pde/build_neumann_laplacian.m, config/default_params.m
%   - Downstream Callers:src/engine/step_simulation.m, src/engine/init_simulation_state.m
%   - Coupled Modules:   src/pde/step_vegf_pde.m (reads c), src/abm/update_cell_states.m (reads c)
%   - Verification Test: tests/unit/test_step_oxygen_pde.m, tests/science/test_krogh_diffusion_limit.m,
%                        tests/science/test_mass_conservation.m
%
% INPUTS:       grid.phi_total, grid.phi_viable [Ny x Nx] cell area fractions [-];
%               vessel_map [Ny x Nx] perfused-vessel radius weight r_eff/r0_vessel [-] (compute_vessel_source_map, perfused);
%               host_bed [Ny x Nx] surviving fraction of the host capillary bed in [0,1]
%               (src/vasculature/update_host_bed.m); params
% OUTPUTS:      c [Ny x Nx] normalized oxygen [-]
% ASSUMPTIONS:  O2 relaxes in L^2/D_c ~ 0.14 h over 1 mm << dt_bio = 0.5 h, so dc/dt = 0
%               (quasi-steady). Linear uptake (no Michaelis-Menten) keeps the system linear,
%               SPD and an M-matrix, so 0 <= c <= c_blood holds without clipping.
%               Host tissue carries a capillary bed whose supply P_host and uptake lambda_c_host
%               scale with host_bed.
%
% PARAMETERS & UNITS:
%   - D_c [mm^2/h], k_uptake_c, lambda_c_host, P_c, P_host [1/h], c_blood [-]
% ========================================================================
p = params.pde;
[Ny, Nx] = size(grid.phi_total);
n = Ny * Nx;
host = host_bed;

U = p.k_uptake_c * grid.phi_viable + p.lambda_c_host * host;   % Ref: SPEC 2.2A — U_c
P = p.P_c * vessel_map + p.P_host * host;                      % Ref: [Owen2009] — S_c = P (c_b - c)
if ~any(P(:) > 0)
    error('step_oxygen_pde:noSource', 'No oxygen source: pure-Neumann problem is singular.');
end

% Ref: SPEC 2.2A at steady state — -D_c lap(c) + (U + P) c = P c_blood
A = -p.D_c * build_neumann_laplacian(Ny, Nx, params.domain.dx) + spdiags(U(:) + P(:), 0, n, n);
c = reshape(A \ (P(:) * p.c_blood), Ny, Nx);

if ~all(isfinite(c(:))) || min(c(:)) < 0 || max(c(:)) > p.c_blood * (1 + 1e-12)
    error('step_oxygen_pde:bounds', 'Oxygen left [0, c_blood]: min %g max %g.', min(c(:)), max(c(:)));
end
end
