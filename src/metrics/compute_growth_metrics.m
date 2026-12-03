function m = compute_growth_metrics(state, params)
%% ========================================================================
% FILE:         src/metrics/compute_growth_metrics.m
% ROLE:         Extract scalar growth observables (cell counts, footprint radius and areas, hypoxic fraction) from a state.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure observable extraction (SPEC section 5)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/project_cells_to_grid.m, src/abm/compute_tumor_masks.m, src/metrics/compute_open_cavity_area.m,
%                        src/abm/largest_component.m, src/metrics/compute_edge_modes.m, state (incl. state.counts) from src/engine/*
%   - Downstream Callers:src/engine/run_single_simulation.m, experiments/run_snapshot_series.m; Phase 3 classify_switch_regime.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_compute_growth_metrics.m, tests/science/test_krogh_diffusion_limit.m
%
% INPUTS:       state (cells, fields.c, vessels); params.domain, params.abm.c_nec, params.metrics.envelope_radius,
%               params.vasc.Q_perfused
% OUTPUTS:      m.t [h], N_prolif, N_hyp, N_nec, N_anoxic [-], R_eff [mm], A_closed, A_enclosed [mm^2],
%               hypoxic_fraction [-]. A_enclosed - A_closed = enclosed void area (run 28: void collapse);
%               N_anoxic = live cells with O2 below c_nec (the necrosis timer is running);
%               A_cavity_open [mm^2] = cavity open to the exterior inside the envelope (decision 2.0d);
%               N_sprout_segments, N_perfused_sprout_segments [-] = non-parent vessel segments, and those carrying flow.
%               N_shed [-] = cells outside the largest enclosed component (shed fragments);
%               n_born, n_died, n_removed [-] = cumulative divisions, necrotic transitions and lysed removals since t = 0;
%               edge_modes [-] = 1x12 relative edge amplitudes A_l, l = 1..12, from compute_edge_modes.
% ASSUMPTIONS:  R_eff = sqrt(A/pi), A = enclosed tumor area from compute_tumor_masks
%               (packing gaps bridged, interior holes filled), so a hollow tumor reports
%               its outer size.
% ========================================================================
grid = project_cells_to_grid(state.cells, params);
s = state.cells.state;
m.t = state.t;
m.N_prolif = nnz(s == 1);
m.N_hyp = nnz(s == 2);
m.N_nec = nnz(s == 3);
[closed, enclosed] = compute_tumor_masks(grid.phi_total, params);
d = params.domain;
m.R_eff = sqrt(nnz(enclosed) * d.dx * d.dy / pi);
m.A_closed = nnz(closed) * d.dx * d.dy;
m.A_enclosed = nnz(enclosed) * d.dx * d.dy;
m.A_cavity_open = compute_open_cavity_area(closed, enclosed, params);
ci = sub2ind([d.Ny, d.Nx], floor(state.cells.pos(:, 2) / d.dy) + 1, floor(state.cells.pos(:, 1) / d.dx) + 1);
cx = state.fields.c(ci);
m.N_anoxic = nnz(s ~= 3 & cx < params.abm.c_nec);
m.hypoxic_fraction = m.N_hyp / max(m.N_prolif + m.N_hyp, 1);
e = state.vessels.edges; sprout = ~(state.vessels.nodes.is_parent(e.node_a) & state.vessels.nodes.is_parent(e.node_b));
m.N_sprout_segments = nnz(sprout);
m.N_perfused_sprout_segments = nnz(sprout & abs(e.Q) > params.vasc.Q_perfused);
main = largest_component(enclosed);
m.N_shed = nnz(~main(ci));                          % cells outside the main body
m.n_born = state.counts.born;
m.n_died = state.counts.died;
m.n_removed = state.counts.removed;
m.edge_modes = compute_edge_modes(state.cells, 12).';   % A_l, l = 1..12, relative amplitudes
end
