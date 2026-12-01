function [vessels, id] = add_vessel_segment(vessels, from, pos, r0)
%% ========================================================================
% FILE:         src/vasculature/add_vessel_segment.m
% ROLE:         Append one vessel segment from an existing node to a new tip node (graph bookkeeping only).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — data-structure utility (SPEC 2.4 graph contract)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/init_host_vessels.m (field layout)
%   - Downstream Callers:src/vasculature/{initiate_sprouts, branch_tips, migrate_tips}.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_add_vessel_segment.m
%
% INPUTS:       vessels graph; from — id of an existing node; pos [1 x 2] new node position [mm]; r0 radius [mm]
% OUTPUTS:      vessels with one new node (is_tip, not parent, pressure NaN) and one new edge (from -> id) with
%               r_eff = r0, Q = NaN, zero_Q_time = age = stress_load = 0; id of the new node.
%               The node the segment grows from stops being a tip. The new node's base is the parent-vessel node
%               its sprout started from.
% ASSUMPTIONS:  Nodes and edges are column-stacked arrays (no deletion here; pruning is a separate step).
% ========================================================================
if from < 1 || from > numel(vessels.nodes.id) || from ~= round(from)
    error('add_vessel_segment:node', 'Node %g does not exist.', from);
end
id = numel(vessels.nodes.id) + 1;
vessels.nodes.id(id, 1) = id;
vessels.nodes.pos(id, :) = pos;
vessels.nodes.pressure(id, 1) = NaN;
vessels.nodes.is_parent(id, 1) = false;
vessels.nodes.is_tip(id, 1) = true;
vessels.nodes.is_tip(from) = false;
if vessels.nodes.is_parent(from), vessels.nodes.base(id, 1) = from; else, vessels.nodes.base(id, 1) = vessels.nodes.base(from); end
e = numel(vessels.edges.node_a) + 1;
vessels.edges.node_a(e, 1) = from;
vessels.edges.node_b(e, 1) = id;
vessels.edges.r0(e, 1) = r0;
vessels.edges.r_eff(e, 1) = r0;
vessels.edges.Q(e, 1) = NaN;
vessels.edges.zero_Q_time(e, 1) = 0;
vessels.edges.age(e, 1) = 0;
vessels.edges.stress_load(e, 1) = 0;
end
