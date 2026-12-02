function vessels = apply_stress_collapse(vessels, sigma_map, params)
%% ========================================================================
% FILE:         src/vasculature/apply_stress_collapse.m
% ROLE:         Shrink each vessel segment's effective radius by the local compressive tissue stress (solid-stress collapse).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Jain2014] Jain, Martin, Stylianopoulos (2014). Annu Rev Biomed Eng 16:321-346. DOI: 10.1146/annurev-bioeng-071813-105259
%                | Used for: solid stress compresses and collapses tumour vessels (SPEC 2.4 rule r_eff = r0 max(0, 1 - sigma/sigma_collapse))
%   - [Stylianopoulos2012] Stylianopoulos et al. (2012). PNAS 109(38):15101-15108. DOI: 10.1073/pnas.1213353109
%                | Used for: measured interior stresses 0.37-8.0 kPa (murine) that compress vessels; no threshold given
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721. DOI: 10.1007/s00285-008-0213-z
%                | Used for: minimum radius R_MIN = 1 um (Table 3); luminal pressures 15-25 mmHg behind the sigma_collapse derivation
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/project_cells_to_grid.m (stress field, via the engine in step 2.9), src/vasculature/init_host_vessels.m
%   - Downstream Callers:src/engine/step_vasculature.m, src/engine/relax_vessel_network.m; src/vasculature/solve_vessel_flow.m reads r_eff
%   - Coupled Modules:   src/vasculature/prune_vessels.m (collapsed segments count as unperfused)
%   - Verification Test: tests/unit/test_apply_stress_collapse.m, tests/science/test_vessel_collapse.m
%
% INPUTS:       vessels graph (nodes.pos [mm], edges.node_a/node_b, edges.r0 [mm]); sigma_map [Ny x Nx] local
%               compressive stress [Pa]; params.domain, params.vasc.sigma_collapse [Pa], params.vasc.r_min [mm]
% OUTPUTS:      vessels with edges.stress_load [Pa] (stress at the segment midpoint) and edges.r_eff [mm]
% ASSUMPTIONS:  A segment feels the stress of the pixel holding its midpoint. Radii below r_min snap to 0 (closed),
%               which also keeps the viscosity law away from its 0.55 um singularity; flow therefore stops at
%               sigma_collapse (1 - r_min/r0), slightly below sigma_collapse (0.875 of it for an 8 um vessel). Collapse is reversible:
%               r_eff follows the current stress (decompression reopens vessels, [Stylianopoulos2012]).
%
% PARAMETERS & UNITS:
%   - sigma_collapse: stress at which a segment closes completely [Pa]
%   - r_min: smallest radius that carries flow [mm]
% ========================================================================
d = params.domain;
if ~isequal(size(sigma_map), [d.Ny, d.Nx])
    error('apply_stress_collapse:size', 'Stress map is %d x %d, expected %d x %d.', size(sigma_map), d.Ny, d.Nx);
end
mid = (vessels.nodes.pos(vessels.edges.node_a, :) + vessels.nodes.pos(vessels.edges.node_b, :)) / 2;
s = sigma_map(sub2ind([d.Ny, d.Nx], floor(mid(:, 2) / d.dy) + 1, floor(mid(:, 1) / d.dx) + 1));
r = vessels.edges.r0 .* max(0, 1 - s / params.vasc.sigma_collapse);   % Ref: [Jain2014], SPEC 2.4 — r_eff = r0 max(0, 1 - sigma/sigma_collapse)
r(r < params.vasc.r_min) = 0;                                          % Ref: [Owen2009] Table 3 R_MIN — below it, no flow
vessels.edges.stress_load = s;
vessels.edges.r_eff = r;
end
