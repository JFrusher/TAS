function pos = apply_tissue_flow(pos, lost, phi_total, params)
%% ========================================================================
% FILE:         src/abm/apply_tissue_flow.m
% ROLE:         Move cells with the incompressible tissue flow driven by lysis sinks and surface tension on every free boundary (outer edge and holes).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1976] Greenspan (1976). J Theor Biol 56(1):229-242.
%                DOI: 10.1016/S0022-5193(76)80054-9 | Used for: Darcy flow u = -grad(P) of incompressible tissue
%   - [Greenspan1972] Greenspan (1972). Stud Appl Math 51(4):317-340.
%                DOI: 10.1002/sapm1972514317 | Used for: necrotic volume loss as the flow's sink
%   - [Mombach2005] Mombach et al. (2005). Physica A 352(2-4):525-534.
%                DOI: 10.1016/j.physa.2005.02.008 | Used for: tissue as a liquid with surface tension, so a
%                cavity edge relaxes under Laplace-Young pressure like the outer edge (rate via gamma)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/lyse_necrotic_cells.m (lost), src/abm/project_cells_to_grid.m (phi_total),
%                        src/abm/compute_tumor_masks.m, src/abm/largest_component.m, src/pde/solve_tissue_pressure.m,
%                        src/pde/compute_boundary_curvature.m
%   - Downstream Callers:src/engine/step_simulation.m
%   - Coupled Modules:   src/abm/compute_solid_stress.m (relaxes residual overlaps afterwards)
%   - Verification Test: tests/unit/test_apply_tissue_flow.m, tests/science/test_krogh_diffusion_limit.m
%
% INPUTS:       pos [N x 2] mm; lost.pos [M x 2] mm, lost.area [M x 1] mm^2 (lysis this step); params.abm.r_cell (mask);
%               phi_total [Ny x Nx] occupancy after lysis [-]; params.domain, params.pde.gamma_tension,
%               params.pde.curv_smooth, params.time.dt_bio
% OUTPUTS:      pos [N x 2] mm moved by one step of the flow
% ASSUMPTIONS:  Sinks q = lysis area / cell area, on the grid, on the tissue body only. Tissue = the
%               closed footprint; every hole in it (a cavity open to the exterior or sealed) is a free
%               boundary with Laplace-Young pressure gamma_tension*dt_bio*kappa, like the outer edge.
%               Surface tension closes a hole (kappa < 0 on its edge) at the rate gamma sets, so sealing
%               a cavity changes nothing. Before, a sealed cavity was a sink removed in one step: run 28
%               (EXPERIMENT_LOG, D6) showed a 1 mm^2 cavity vanishing in 0.5 h and a synchronous
%               necrosis wave 6 h later. Lysis on a pixel off the body (open cleft, hole) frees area
%               at a free boundary, which recedes by itself, so it drives no interior flow (runs H-N
%               crashed when it did). Explicit step: refuses gamma above
%               curv_smooth^3 e^1.5 / (3^1.5 dt_bio), where no mode relaxes past zero in one step.
%               One explicit step u = -grad(P) per dt_bio; div(u) = -q, so the free boundary
%               retreats by exactly the lost area, for any tumor shape. Replaces the
%               centroid-radial drift, which assumed a near-circular tumor and lost validity
%               once edge roughness passed ~0.1 (run G). The flow acts on the main body only (largest
%               component of the closed mask): a shed cell is below the curvature scale curv_smooth,
%               and as its own island it was pushed by neighbours' smoothed curvature until it left
%               the grid (run Q crash). Cells off the main body move by mechanics only.
% ========================================================================
dom = params.domain;
body = largest_component(compute_tumor_masks(phi_total, params));   % main body only (run Q); holes are free boundaries (run 28)
q = zeros(size(body));
if ~isempty(lost.area)
    idx = sub2ind([dom.Ny, dom.Nx], floor(lost.pos(:, 2) / dom.dy) + 1, floor(lost.pos(:, 1) / dom.dx) + 1);
    q = reshape(accumarray(idx, lost.area, [dom.Ny * dom.Nx, 1]), dom.Ny, dom.Nx) / (dom.dx * dom.dy);
end
q(~body) = 0;                                         % area lost on a free boundary: it just recedes, no interior flow
gamma = params.pde.gamma_tension;
if ~any(q(:)) && gamma == 0
    return;                                           % no sinks and no surface tension: no flow
end
P_out = zeros(size(q));
if gamma > 0
    s = params.pde.curv_smooth; dt = params.time.dt_bio;
    gamma_max = s^3 * exp(1.5) / (3^1.5 * dt);       % no-overshoot bound for every mode (docs/LITERATURE_NOTES.md)
    if gamma > gamma_max
        error('apply_tissue_flow:tensionUnstable', ...
              'gamma_tension %.3g mm^3/h exceeds the explicit-step bound %.3g (curv_smooth %.3g mm, dt_bio %.3g h).', gamma, gamma_max, s, dt);
    end
    P_out = gamma * dt * compute_boundary_curvature(body, params);   % Ref: Laplace-Young P = gamma*kappa
end
P = solve_tissue_pressure(q, body, P_out, params);
[Px, Py] = gradient(P, dom.dx, dom.dy);               % central differences [mm]
x = ((1:dom.Nx) - 0.5) * dom.dx;
y = ((1:dom.Ny) - 0.5) * dom.dy;
on = body(sub2ind(size(body), floor(pos(:, 2) / dom.dy) + 1, floor(pos(:, 1) / dom.dx) + 1));
pos(on, :) = pos(on, :) - [interp2(x, y, Px, pos(on, 1), pos(on, 2)), interp2(x, y, Py, pos(on, 1), pos(on, 2))];  % Ref: [Greenspan1976] — u = -grad(P)
end
