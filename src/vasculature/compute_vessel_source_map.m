function vmap = compute_vessel_source_map(vessels, params, which)
%% ========================================================================
% FILE:         src/vasculature/compute_vessel_source_map.m
% ROLE:         Rasterize vessel nodes into a [Ny x Nx] map weighted by lumen radius, for the PDE source and uptake terms.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721.
%                DOI: 10.1007/s00285-008-0213-z | Used for: Eq. (5) O2 source 2*pi*R*P(C_b - C), so supply scales
%                with radius; a vessel with zero flow delivers no oxygen (p. 694)
%   - [Anderson1998] Anderson & Chaplain (1998). Bull Math Biol 60(5):857-899.
%                DOI: 10.1006/bulm.1998.0042 | Used for: VEGF uptake by endothelial cells, whether or not they carry flow
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/init_host_vessels.m (vessels), apply_stress_collapse.m / adapt_vessel_radii.m (r_eff)
%   - Downstream Callers:src/engine/step_simulation.m, src/engine/init_simulation_state.m
%   - Coupled Modules:   src/pde/step_oxygen_pde.m ('perfused'), src/pde/step_vegf_pde.m ('all')
%   - Verification Test: tests/unit/test_compute_vessel_source_map.m, tests/science/test_vessel_radius_supply.m
%
% INPUTS:       vessels.nodes (pos [mm], is_parent), vessels.edges (node_a, node_b, r_eff [mm], Q [mm^3/s]); params.domain,
%               params.vasc.{Q_perfused [mm^3/s], r0_vessel [mm]}; which — 'perfused' (O2 supply), 'all' (VEGF uptake) or
%               'perfused_unweighted' (ablations A5/A6: perfused nodes, every open segment at weight 1)
% OUTPUTS:      vmap [Ny x Nx] >= 0 — per grid cell, the largest r_eff/r0_vessel of the selected nodes in it [-]
%               (1 for an unstressed parent vessel, 0.4 for a 4 um sprout, 0 where no selected node lies)
% ASSUMPTIONS:  A node's weight is the largest r_eff/r0_vessel of its selected incident segments (surface per length
%               ~ 2*pi*R, [Owen2009] Eq. 5). 'perfused': parent nodes always count (they carry the boundary pressures),
%               with all their segments; other nodes count through segments with |Q| > Q_perfused (a numerical floor:
%               blind sprouts carry round-off ~1e-19 mm^3/s, a perfused loop ~1e-5). 'all': every segment counts.
%               Cells holding several nodes take the largest weight, so node spacing does not change the supply.
%               'perfused_unweighted' is the rule before fff13a3 except that closed segments (r_eff = 0) stay excluded,
%               so it removes only the radius weighting (parents do close: up to 28 of 798 segments in runs 52-54).
% ========================================================================
if ~any(strcmp(which, {'perfused', 'all', 'perfused_unweighted'}))
    error('compute_vessel_source_map:which', 'which must be ''perfused'', ''all'' or ''perfused_unweighted'', got ''%s''.', which);
end
d = params.domain; e = vessels.edges; n = size(vessels.nodes.pos, 1);
w = e.r_eff / params.vasc.r0_vessel;                       % Ref: [Owen2009] Eq. (5) — supply ~ 2*pi*R
if strcmp(which, 'perfused_unweighted'), w = double(w > 0); end   % ablation: open segments at full weight
node_w = @(sel) accumarray([e.node_a(sel); e.node_b(sel)], [w(sel); w(sel)], [n 1], @max, 0);
wn = node_w(true(size(w)));                                 % 'all': every segment
if ~strcmp(which, 'all')
    par = vessels.nodes.is_parent;
    wp = wn(par);                                          % parents: all their own segments
    wn = node_w(abs(e.Q) > params.vasc.Q_perfused);         % others: flowing segments only (NaN Q: no flow)
    wn(par) = wp;
end
k = wn > 0;
p = vessels.nodes.pos(k, :);
idx = sub2ind([d.Ny, d.Nx], floor(p(:, 2) / d.dy) + 1, floor(p(:, 1) / d.dx) + 1);
vmap = reshape(accumarray(idx, wn(k), [d.Ny * d.Nx 1], @max, 0), d.Ny, d.Nx);
end
