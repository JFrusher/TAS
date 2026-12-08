function vessels = init_host_vessels(params)
%% ========================================================================
% FILE:         src/vasculature/init_host_vessels.m
% ROLE:         Build the graph of the two straight parent host vessels on the domain flanks.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721.
%                DOI: 10.1007/s00285-008-0213-z | Used for: vessel network as node/segment graph
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m (vasc.x_parent, vasc.r0_vessel, domain)
%   - Downstream Callers:src/vasculature/add_vessel_segment.m (field layout), src/engine/init_simulation_state.m
%   - Coupled Modules:   src/vasculature/compute_vessel_source_map.m; Phase 2 sprouting/perfusion
%   - Verification Test: tests/test_seed_determinism.m
%
% INPUTS:       params
% OUTPUTS:      vessels.nodes (id, pos [mm], pressure, is_parent, is_tip, base — id of the parent node a sprout grew from),
%               vessels.edges (node_a, node_b, r0 [mm], r_eff [mm], Q, zero_Q_time [h], age [h], stress_load [Pa])
%               — the SPEC 2.4 graph contract; new segments are appended by src/vasculature/add_vessel_segment.m
% ASSUMPTIONS:  One node per grid-cell centre along each vertical vessel. Pressure and Q
%               are NaN until the Phase 2 Poiseuille solver sets them; parent vessels count
%               as perfused by definition (they are the flow boundary).
% ========================================================================
d = params.domain;
y = ((1:d.Ny)' - 0.5) * d.dy;
nx = numel(params.vasc.x_parent);
ny = numel(y);
X = repmat(params.vasc.x_parent(:)', ny, 1);
Y = repmat(y, 1, nx);
nn = numel(X);

vessels.nodes.id        = (1:nn)';
vessels.nodes.pos       = [X(:), Y(:)];
vessels.nodes.pressure  = nan(nn, 1);
vessels.nodes.is_parent = true(nn, 1);
vessels.nodes.is_tip    = false(nn, 1);
vessels.nodes.base      = (1:nn)';               % sprout base node (own id for parent nodes)

ids = reshape(1:nn, ny, nx);
na = ids(1:end-1, :);
nb = ids(2:end, :);
ne = numel(na);
vessels.edges.node_a      = na(:);
vessels.edges.node_b      = nb(:);
vessels.edges.r0          = params.vasc.r0_vessel * ones(ne, 1);
vessels.edges.r_eff       = vessels.edges.r0;
vessels.edges.Q           = nan(ne, 1);
vessels.edges.zero_Q_time = zeros(ne, 1);
vessels.edges.age         = zeros(ne, 1);
vessels.edges.stress_load = zeros(ne, 1);
end
