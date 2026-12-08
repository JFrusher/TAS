function n = count_perfused_sprout_nodes_inside(vessels, mask, params)
%% ========================================================================
% FILE:         analysis/count_perfused_sprout_nodes_inside.m
% ROLE:         Count the non-parent vessel nodes on a perfused segment that lie inside a grid mask.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — observable for the switch test (docs/EXPERIMENT_LOG.md, baseline H4; earlier D12)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   recorded snapshots (vessels.nodes.{pos, is_parent}, vessels.edges.{node_a, node_b, Q});
%                        mask from src/abm/compute_tumor_masks.m (enclosed)
%   - Downstream Callers:analysis/first_perfused_sprout_inside.m
%   - Coupled Modules:   analysis/draw_tumour_vessels.m (same perfused rule: |Q| > vasc.Q_perfused)
%   - Verification Test: tests/unit/test_count_perfused_sprout_nodes_inside.m
%
% INPUTS:       vessels — one snapshot's network; mask [Ny x Nx] logical; params — domain.dx/dy [mm], vasc.Q_perfused
% OUTPUTS:      n — number of distinct non-parent nodes that end a segment with |Q| > Q_perfused and sit in a
%               mask cell (cell index floor(pos/dx) + 1, as src/vasculature/initiate_sprouts.m)
% PARAMETERS & UNITS:
%   - vasc.Q_perfused: flow above which a segment counts as perfused [same units as edges.Q]
% ========================================================================
e = vessels.edges;
on = abs(e.Q) > params.vasc.Q_perfused;
nodes = unique([e.node_a(on); e.node_b(on)]);
nodes = nodes(~vessels.nodes.is_parent(nodes));
pos = vessels.nodes.pos(nodes, :);
d = params.domain;
n = nnz(mask(sub2ind(size(mask), floor(pos(:, 2) / d.dy) + 1, floor(pos(:, 1) / d.dx) + 1)));
end
