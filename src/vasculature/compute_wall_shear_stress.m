function tau = compute_wall_shear_stress(vessels)
%% ========================================================================
% FILE:         src/vasculature/compute_wall_shear_stress.m
% ROLE:         Wall shear stress of every vessel segment from the solved nodal pressures (Poiseuille).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721. DOI: 10.1007/s00285-008-0213-z
%                | Used for: WSS from segment pressure drop (Sect. 2.1, "tau_w = R dP / L"). Here the Poiseuille wall
%                stress tau = r |dP| / (2 L), which equals Owen's form if his R is the diameter (to confirm).
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/solve_vessel_flow.m (nodes.pressure), src/vasculature/apply_stress_collapse.m (r_eff)
%   - Downstream Callers:src/vasculature/prune_vessels.m, src/engine/relax_vessel_network.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_compute_wall_shear_stress.m
%
% INPUTS:       vessels graph (nodes.pos [mm], nodes.pressure [Pa], edges.node_a/node_b, edges.r_eff [mm])
% OUTPUTS:      tau [m x 1] wall shear stress [Pa]; 0 for closed segments (r_eff = 0), NaN for unperfused ones (NaN pressure)
% ASSUMPTIONS:  Fully developed Poiseuille flow in each segment: tau = 4 mu Q / (pi r^3) = r |dP| / (2 L).
% ========================================================================
a = vessels.edges.node_a; b = vessels.edges.node_b;
L = sqrt(sum((vessels.nodes.pos(b, :) - vessels.nodes.pos(a, :)).^2, 2));
tau = vessels.edges.r_eff .* abs(vessels.nodes.pressure(a) - vessels.nodes.pressure(b)) ./ (2 * L);
tau(vessels.edges.r_eff == 0) = 0;
end
