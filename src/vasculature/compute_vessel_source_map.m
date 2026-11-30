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
% INPUTS:       vessels.nodes (pos [mm], is_parent); params.domain
% OUTPUTS:      vmap [Ny x Nx] in {0,1} — grid cell holds a perfused vessel node
% ASSUMPTIONS:  Phase 1: only parent vessels are perfused (psi(Q) = 1). Phase 2 extends the
%               perfused set with anastomosed neo-vessels (Q > 0).
% ========================================================================
d = params.domain;
p = vessels.nodes.pos(vessels.nodes.is_parent, :);
idx = sub2ind([d.Ny, d.Nx], floor(p(:, 2) / d.dy) + 1, floor(p(:, 1) / d.dx) + 1);
vmap = zeros(d.Ny, d.Nx);
vmap(idx) = 1;
end
