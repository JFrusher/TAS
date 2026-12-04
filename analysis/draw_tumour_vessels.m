function draw_tumour_vessels(snap, params)
%% ========================================================================
% FILE:         analysis/draw_tumour_vessels.m
% ROLE:         Draw one snapshot into the current axes: cells by state, parent vessels, and sprout segments
%               split into perfused and unperfused.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization of recorded state
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   recorded snapshots (src/engine/run_single_simulation.m: cells.pos, cells.state, vessels)
%   - Downstream Callers:analysis/plot_vessel_snapshots.m, analysis/write_growth_animation.m
%   - Coupled Modules:   analysis/plot_spatial_snapshots.m (same Okabe-Ito state colours)
%   - Verification Test: tests/unit/test_readme_assets.m
%
% INPUTS:       snap — one snapshot (t [h], cells.pos [mm], cells.state 1/2/3, vessels.nodes.{pos, is_parent},
%               vessels.edges.{node_a, node_b, Q}); params — the run's params (domain.Lx/Ly, vasc.Q_perfused)
% OUTPUTS:      none (draws; axis equal over the whole domain)
% ========================================================================
stc = [0 158 115; 230 159 0; 90 90 90] / 255;                         % proliferating, hypoxic, necrotic
hold on;
c = snap.cells;
for st = 3:-1:1
    m = c.state == st;
    scatter(c.pos(m, 1), c.pos(m, 2), 1.5, stc(st, :), 'filled');
end
v = snap.vessels; e = v.edges; P = v.nodes.pos;
par = v.nodes.is_parent(e.node_a) & v.nodes.is_parent(e.node_b);
fl = abs(e.Q) > params.vasc.Q_perfused;
seg = {~par & ~fl, ~par & fl, par};                                   % drawn in this order: unperfused under perfused
sty = {[0.85 0.6 0.7], 0.6; [0.8 0 0.2], 1.4; [0.45 0 0.1], 2.2};
for k = 1:3
    i = find(seg{k});
    X = [P(e.node_a(i), 1)'; P(e.node_b(i), 1)'; nan(1, numel(i))];
    Y = [P(e.node_a(i), 2)'; P(e.node_b(i), 2)'; nan(1, numel(i))];
    plot(X(:), Y(:), '-', 'color', sty{k, 1}, 'linewidth', sty{k, 2});
end
axis equal; axis([0 params.domain.Lx 0 params.domain.Ly]); box on;
end
