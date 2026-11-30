function P = solve_tissue_pressure(q, inside, P_out, params)
%% ========================================================================
% FILE:         src/pde/solve_tissue_pressure.m
% ROLE:         Solve the tissue pressure Poisson problem lap(P) = q on the tumor with prescribed pressure outside it.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1976] Greenspan (1976). J Theor Biol 56(1):229-242.
%                DOI: 10.1016/S0022-5193(76)80054-9 | Used for: incompressible tissue, Darcy flow
%                u = -grad(P), div(u) = volume source, P = 0 on the free tumor boundary
%   - [LeVeque2007] LeVeque (2007). SIAM. DOI: 10.1137/1.9780898717839 | Used for: 5-point Dirichlet Poisson
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/apply_tissue_flow.m (q, inside), src/pde/build_neumann_laplacian.m
%   - Downstream Callers:src/abm/apply_tissue_flow.m
%   - Coupled Modules:   src/abm/compute_tumor_masks.m (defines inside)
%   - Verification Test: tests/unit/test_solve_tissue_pressure.m
%
% INPUTS:       q [Ny x Nx] area lost this step per unit area (sink density) [-];
%               inside [Ny x Nx] logical tumor mask; P_out [Ny x Nx] pressure imposed in the
%               cells just outside the tumor [mm^2] (0: free boundary; gamma*dt*kappa: surface
%               tension, Laplace-Young); params.domain
% OUTPUTS:      P [Ny x Nx] displacement potential [mm^2]; equals P_out outside the tumor
% ASSUMPTIONS:  The tumor does not touch the domain edge, so every inside row of the
%               Neumann Laplacian is the full 5-point stencil; the outside columns move to the
%               right-hand side, imposing P = P_out there (Dirichlet). Sinks outside the tumor are an error.
% ========================================================================
if any(q(~inside) ~= 0)
    error('solve_tissue_pressure:sinkOutside', 'Sink density outside the tumor mask.');
end
if any(any(inside([1 end], :))) || any(any(inside(:, [1 end])))
    error('solve_tissue_pressure:edge', 'Tumor mask touches the domain edge.');
end
[Ny, Nx] = size(q);
L = build_neumann_laplacian(Ny, Nx, params.domain.dx);
P = P_out;
P(inside) = L(inside(:), inside(:)) \ (q(inside) - L(inside(:), ~inside(:)) * P_out(~inside));   % Ref: [Greenspan1976] — lap(P) = q, P = P_out outside
end
