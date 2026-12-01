function vmap = compute_vessel_source_map(vessels, params)
%% ========================================================================
% FILE:         src/vasculature/compute_vessel_source_map.m
% ROLE:         Rasterize perfused vessel nodes into a [Ny x Nx] indicator used as PDE source/uptake weight.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721.
%                DOI: 10.1007/s00285-008-0213-z | Used for: O2 extravasation only from perfused vessels
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/init_host_vessels.m (vessels)
%   - Downstream Callers:src/engine/step_simulation.m, src/engine/init_simulation_state.m
%   - Coupled Modules:   src/pde/step_oxygen_pde.m, src/pde/step_vegf_pde.m
%   - Verification Test: tests/test_krogh_diffusion_limit.m
%
% INPUTS:       vessels.nodes (pos [mm], is_parent), vessels.edges (node_a, node_b, Q [mm^3/s]); params.domain,
%               params.vasc.Q_perfused [mm^3/s]
% OUTPUTS:      vmap [Ny x Nx] in {0,1} — grid cell holds a perfused vessel node
% ASSUMPTIONS:  Parent vessels always supply (they carry the boundary pressures); any other node supplies while a
%               segment touching it carries flow (|Q| > Q_perfused, a numerical floor:
%               blind sprouts carry round-off ~1e-19 mm^3/s, a perfused capillary loop ~1e-5 mm^3/s). Blind sprouts and collapsed segments carry none, so they
%               do not supply oxygen ([Owen2009]: a vessel with zero flow delivers no oxygen).
% ========================================================================
d = params.domain;
e = vessels.edges; on = abs(e.Q) > params.vasc.Q_perfused;   % segments that carry flow (NaN Q: not yet solved)
perf = vessels.nodes.is_parent;
perf([e.node_a(on); e.node_b(on)]) = true;
p = vessels.nodes.pos(perf, :);
idx = sub2ind([d.Ny, d.Nx], floor(p(:, 2) / d.dy) + 1, floor(p(:, 1) / d.dx) + 1);
vmap = zeros(d.Ny, d.Nx);
vmap(idx) = 1;
end
