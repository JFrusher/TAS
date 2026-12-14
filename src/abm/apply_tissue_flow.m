function pos = apply_tissue_flow(pos, lost, phi_total, params)
%% ========================================================================
% FILE:         src/abm/apply_tissue_flow.m
% ROLE:         Move cells with the incompressible tissue flow that closes area freed by lysis and enclosed voids.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1976] Greenspan (1976). J Theor Biol 56(1):229-242.
%                DOI: 10.1016/S0022-5193(76)80054-9 | Used for: Darcy flow u = -grad(P) of incompressible tissue
%   - [Greenspan1972] Greenspan (1972). Stud Appl Math 51(4):317-340.
%                DOI: 10.1002/sapm1972514317 | Used for: necrotic volume loss as the flow's sink
%   - [Bull2020] Bull et al. (2020). PLoS Comput Biol 16(8):e1007961.
%                DOI: 10.1371/journal.pcbi.1007961 | Used for: necrotic volume is lost gradually (cells
%                "continue to occupy space, but reduce in size" over hours), so voids close at a finite rate
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/lyse_necrotic_cells.m (lost), src/abm/project_cells_to_grid.m (phi_total),
%                        src/abm/compute_tumor_masks.m, src/abm/largest_component.m, src/pde/solve_tissue_pressure.m,
%                        src/pde/compute_boundary_curvature.m
%   - Downstream Callers:src/engine/step_simulation.m
%   - Coupled Modules:   src/abm/compute_solid_stress.m (relaxes residual overlaps afterwards)
%   - Verification Test: tests/unit/test_apply_tissue_flow.m
%
% INPUTS:       pos [N x 2] mm; lost.pos [M x 2] mm, lost.area [M x 1] mm^2 (lysis this step); params.abm.r_cell (mask);
%               phi_total [Ny x Nx] occupancy after lysis [-]; params.domain, params.pde.gamma_tension,
%               params.pde.curv_smooth, params.time.dt_bio, params.abm.tau_void [h]
% OUTPUTS:      pos [N x 2] mm moved by one step of the flow
% ASSUMPTIONS:  Enclosed voids close at a finite rate: each step removes the fraction min(1, dt_bio/tau_void)
%               of the void area (rate-limited sink). Run 28 (EXPERIMENT_LOG, D6): an instant sink
%               removed a sealed 1 mm^2 cavity in one step and caused a synchronous necrosis wave;
%               runs 29-32 (D7): no void sink at all lets the core hollow out and dormancy is lost.
%               Lysis frees only the uncovered space it creates: a pixel covered phi_before = phi_total + q_nom
%               times frees q_nom / max(phi_before, 1). A sink of the full disc area q_nom closed more space than
%               overlapped dead cells free, so packing ran away (k_apo = 0 runs 60-62, 30-fold, out of memory).
%               Sinks q = (lysis area + rate-limited enclosed void area) / cell area, on the grid, inside the
%               tumor only: lysis on a pixel open to the exterior (a cleft reaching the necrotic
%               core: runs H, J, K, L, M, N crashed on it) frees area at the free boundary, which
%               recedes by itself, so it drives no interior flow. Explicit step: refuses gamma above
%               curv_smooth^3 e^1.5 / (3^1.5 dt_bio), where no mode relaxes past zero in one step. Boundary
%               pressure gamma_tension*dt_bio*kappa (Laplace-Young; 0 when gamma_tension = 0). One
%               explicit step u = -grad(P) per dt_bio; div(u) = -q, so the free boundary
%               retreats by exactly the lost area, for any tumor shape. Replaces the
%               centroid-radial drift, which assumed a near-circular tumor and lost validity
%               once edge roughness passed ~0.1 (run G). The flow acts on the main body only (largest
%               component of the enclosed mask): a shed cell is below the curvature scale curv_smooth,
%               and as its own island it was pushed by neighbours' smoothed curvature until it left
%               the grid (run Q crash). Cells off the main body move by mechanics only.
% ========================================================================
dom = params.domain;
[closed, enclosed] = compute_tumor_masks(phi_total, params);
enclosed = largest_component(enclosed);               % main body only (run Q: shed cells drifted off the grid)
q = min(1, params.time.dt_bio / params.abm.tau_void) * double(enclosed & ~closed);   % Ref: [Bull2020] — voids close over tau_void, not in one step (run 28)
if ~isempty(lost.area)
    idx = sub2ind([dom.Ny, dom.Nx], floor(lost.pos(:, 2) / dom.dy) + 1, floor(lost.pos(:, 1) / dom.dx) + 1);
    q_nom = reshape(accumarray(idx, lost.area, [dom.Ny * dom.Nx, 1]), dom.Ny, dom.Nx) / (dom.dx * dom.dy);   % disc area lysed per pixel
    q = q + q_nom ./ max(phi_total + q_nom, 1);       % space really freed: the lysed share of the covered pixel (overlapped discs free less; pile-up, EXPERIMENT_LOG 2026-12-14)
end
q(~enclosed) = 0;                                     % area lost on the free boundary: it just recedes, no interior flow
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
    P_out = gamma * dt * compute_boundary_curvature(enclosed, params);   % Ref: Laplace-Young P = gamma*kappa
end
P = solve_tissue_pressure(q, enclosed, P_out, params);
[Px, Py] = gradient(P, dom.dx, dom.dy);               % central differences [mm]
x = ((1:dom.Nx) - 0.5) * dom.dx;
y = ((1:dom.Ny) - 0.5) * dom.dy;
on = enclosed(sub2ind(size(enclosed), floor(pos(:, 2) / dom.dy) + 1, floor(pos(:, 1) / dom.dx) + 1));
pos(on, :) = pos(on, :) - [interp2(x, y, Px, pos(on, 1), pos(on, 2)), interp2(x, y, Py, pos(on, 1), pos(on, 2))];  % Ref: [Greenspan1976] — u = -grad(P)
end
