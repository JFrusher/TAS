function vessels = solve_vessel_flow(vessels, bc_nodes, bc_pressure, params)
%% ========================================================================
% FILE:         src/vasculature/solve_vessel_flow.m
% ROLE:         Solve steady Poiseuille flow on the vessel graph: nodal pressures and segment flows for given boundary pressures.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721. DOI: 10.1007/s00285-008-0213-z
%                | Used for: Q = pi R^4 dP / (8 mu L), Eq. (18); mass conservation at every non-boundary node (App. A.3)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/init_host_vessels.m (graph), src/vasculature/compute_blood_viscosity.m
%   - Downstream Callers:Phase 2 steps 2.4-2.5 (collapse, pruning) and 2.9 (coupling), planned
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_solve_vessel_flow.m, tests/science/test_poiseuille_network.m
%
% INPUTS:       vessels graph (nodes.pos [mm], edges.node_a/node_b, edges.r_eff [mm]); bc_nodes — node ids with
%               fixed pressure; bc_pressure [Pa] (same size); params.vasc.H_in [-], params.vasc.mu_plasma [Pa s]
% OUTPUTS:      vessels with nodes.pressure [Pa] and edges.Q [mm^3/s] (positive from node_a to node_b)
% ASSUMPTIONS:  Haematocrit H_in in every segment (symmetric splitting, as in [Owen2009]). Segments with r_eff = 0
%               carry no flow. Nodes not connected to any boundary node through open segments have NaN
%               pressure and their segments Q = 0 (unperfused). Which nodes are inlets/outlets is decided by the caller.
% ========================================================================
n = numel(vessels.nodes.id);
if isempty(bc_nodes) || numel(bc_nodes) ~= numel(bc_pressure) || any(~isfinite(bc_pressure))
    error('solve_vessel_flow:bc', 'Need at least one boundary node and one finite pressure per boundary node.');
end
if any(bc_nodes < 1 | bc_nodes > n | bc_nodes ~= round(bc_nodes))
    error('solve_vessel_flow:bcNode', 'Boundary node id out of range.');
end
a = vessels.edges.node_a(:); b = vessels.edges.node_b(:); r = vessels.edges.r_eff(:);
L = sqrt(sum((vessels.nodes.pos(b, :) - vessels.nodes.pos(a, :)).^2, 2));
if any(L <= 0)
    error('solve_vessel_flow:length', 'A segment has zero length.');
end
open = r > 0;
G = zeros(size(r));
G(open) = pi * r(open).^4 ./ (8 * compute_blood_viscosity(r(open), params.vasc.H_in, params) .* L(open));   % Ref: [Owen2009], Eq. (18)
lab = (1:n)';                                            % connected components over open segments (min-label propagation)
prev = [];
while ~isequal(lab, prev)
    prev = lab;
    m = min(lab(a(open)), lab(b(open)));
    lab = min(lab, accumarray([a(open); b(open)], [m; m], [n, 1], @min, n + 1));
end
fed = ismember(lab, lab(bc_nodes));                      % components that touch a boundary node
K = sparse([a; b; a; b], [b; a; a; b], [-G; -G; G; G], n, n);   % weighted graph Laplacian
P = nan(n, 1);
P(bc_nodes) = bc_pressure(:);
in = fed; in(bc_nodes) = false;
P(in) = K(in, in) \ (-K(in, bc_nodes) * P(bc_nodes));   % Kirchhoff: zero net flow at every interior node
Q = G .* (P(a) - P(b));
Q(~fed(a) | ~open) = 0;                                  % unperfused components and closed segments (avoid 0 * NaN)
vessels.nodes.pressure = P;
vessels.edges.Q = Q;
end
