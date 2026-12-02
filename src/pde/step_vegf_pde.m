function v = step_vegf_pde(v, c, grid, vessel_map, params)
%% ========================================================================
% FILE:         src/pde/step_vegf_pde.m
% ROLE:         Advance the VEGF field one dt_pde with a backward-Euler reaction-diffusion step.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [MacGabhann2004] Mac Gabhann & Popel (2004). AJP Heart 286(1):H153-H164.
%                DOI: 10.1152/ajpheart.00254.2003 | Used for: D_v order of magnitude
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721.
%                DOI: 10.1007/s00285-008-0213-z | Used for: hypoxia-driven VEGF source, decay
%   - [Anderson1998] Anderson & Chaplain (1998). Bull Math Biol 60(5):857-899.
%                DOI: 10.1006/bulm.1998.0042 | Used for: endothelial VEGF uptake term
%   - [LeVeque2007] LeVeque (2007). SIAM. DOI: 10.1137/1.9780898717839 | Used for: backward Euler
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/step_oxygen_pde.m (c), src/abm/project_cells_to_grid.m (grid),
%                        src/vasculature/compute_vessel_source_map.m, src/pde/build_neumann_laplacian.m
%   - Downstream Callers:src/engine/step_simulation.m
%   - Coupled Modules:   src/vasculature/initiate_sprouts.m (reads v)
%   - Verification Test: tests/test_mass_conservation.m
%
% INPUTS:       v [Ny x Nx] VEGF at t [-]; c [Ny x Nx] O2 [-]; grid.phi_hyp [-]; vessel_map [-] endothelial radius weight r_eff/r0_vessel of all vessel nodes (compute_vessel_source_map, all); params
% OUTPUTS:      v [Ny x Nx] VEGF at t + dt_pde [-]
% ASSUMPTIONS:  Backward Euler is unconditionally stable, so no CFL limit applies; the
%               matrix is an M-matrix, so v >= 0 holds without clipping. Uptake acts on
%               perfused vessel cells only (no tip cells in Phase 1).
%
% PARAMETERS & UNITS:
%   - D_v [mm^2/h], k_sec_v, k_uptake_v, lambda_v [1/h], dt_pde [h]
% ========================================================================
p = params.pde;
a = params.abm;
dt = params.time.dt_pde;
[Ny, Nx] = size(v);
n = Ny * Nx;

% Ref: SPEC 2.2B — S_v = k_sec rho_hyp (c_hyp - c)/(c_hyp - c_nec); the ramp is limited to [0,1]
ramp = min(max((a.c_hyp - c) / (a.c_hyp - a.c_nec), 0), 1);
S = p.k_sec_v * grid.phi_hyp .* ramp;
U = p.k_uptake_v * vessel_map + p.lambda_v;    % Ref: [Anderson1998] uptake + natural decay

% (I/dt - D_v lap + U) v_new = v_old/dt + S
A = speye(n) / dt - p.D_v * build_neumann_laplacian(Ny, Nx, params.domain.dx) + spdiags(U(:), 0, n, n);
v = reshape(A \ (v(:) / dt + S(:)), Ny, Nx);

if ~all(isfinite(v(:))) || min(v(:)) < 0
    error('step_vegf_pde:bounds', 'VEGF lost non-negativity or finiteness: min %g.', min(v(:)));
end
end
