function L = build_neumann_laplacian(Ny, Nx, dx)
%% ========================================================================
% FILE:         src/pde/build_neumann_laplacian.m
% ROLE:         Build the sparse 5-point finite-volume Laplacian with zero-flux Neumann walls.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [LeVeque2007] LeVeque (2007). Finite Difference Methods for ODEs and PDEs. SIAM.
%                DOI: 10.1137/1.9780898717839 | Used for: 5-point Laplacian, Neumann ghost cells
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m (Nx, Ny, dx)
%   - Downstream Callers:src/pde/step_oxygen_pde.m, src/pde/step_vegf_pde.m
%   - Coupled Modules:   none
%   - Verification Test: tests/test_mass_conservation.m
%
% INPUTS:       Ny, Nx [-] grid size; dx [mm] cell width (dy = dx)
% OUTPUTS:      L [Ny*Nx x Ny*Nx] sparse, acting on field(:) of a [Ny x Nx] array [1/mm^2]
% ASSUMPTIONS:  Cell-centred grid. A wall face carries zero flux (n.grad u = 0), so the
%               boundary row drops that face. L is symmetric with zero column sums, which
%               makes sum(u) exactly conserved by pure diffusion.
% ========================================================================
Dx = neumann_1d(Nx);
Dy = neumann_1d(Ny);
L = (kron(Dx, speye(Ny)) + kron(speye(Nx), Dy)) / dx^2;   % column-major: y fast, x slow
end

function D = neumann_1d(n)
e = ones(n, 1);
D = spdiags([e, -2*e, e], -1:1, n, n);
D(1, 1) = -1;   % Ref: [LeVeque2007] — ghost cell u_0 = u_1 (zero flux) at left wall
D(n, n) = -1;   % same at right wall
end
