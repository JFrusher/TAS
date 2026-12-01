function cells = init_tumor_spheroid(params)
%% ========================================================================
% FILE:         src/abm/init_tumor_spheroid.m
% ROLE:         Create the initial avascular tumor cell cluster at the domain centre.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Drasdo2005] Drasdo & Hoehme (2005). Phys Biol 2(3):133-147.
%                DOI: 10.1088/1478-3975/2/3/001 | Used for: centre-based cells, small seed spheroid
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m
%   - Downstream Callers:src/engine/init_simulation_state.m
%   - Coupled Modules:   src/abm/update_cell_states.m, src/abm/compute_solid_stress.m
%   - Verification Test: tests/test_seed_determinism.m
%
% INPUTS:       params (abm.R0, abm.r_cell, abm.T_cycle, domain)
% OUTPUTS:      cells struct: pos [N x 2] mm, state [N x 1] uint8, age, hyp_time [h],
%               radius [mm], sigma [Pa]
% ASSUMPTIONS:  Touching hexagonal packing inside R0 (gives N0 ~ 200 for R0 = 150 um,
%               so N0 is derived, not set). Cycle phases desynchronized by U(0, T_cycle)
%               drawn from the seeded global RNG.
% ========================================================================
a = params.abm;
r = a.r_cell;
centre = [params.domain.Lx, params.domain.Ly] / 2;

h = sqrt(3) * r;                                % hex row spacing for 2r neighbour distance
[iy, ix] = ndgrid(-ceil(a.R0 / h):ceil(a.R0 / h), -ceil(a.R0 / (2*r)) - 1:ceil(a.R0 / (2*r)) + 1);
xy = [2*r*ix(:) + r*mod(iy(:), 2), h*iy(:)];
xy = xy(sum(xy.^2, 2) <= a.R0^2, :);
N = size(xy, 1);

cells.pos      = xy + centre;
cells.state    = ones(N, 1, 'uint8');           % 1 = proliferative
cells.age      = a.T_cycle * rand(N, 1);        % cycle timer [h]
cells.hyp_time = zeros(N, 1);                   % time spent below c_nec [h]
cells.radius   = r * ones(N, 1);                % [mm]
cells.sigma    = zeros(N, 1);                   % compressive stress [Pa]
end
