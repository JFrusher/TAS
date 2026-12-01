function vessels = prune_vessels(vessels, tau, params)
%% ========================================================================
% FILE:         src/vasculature/prune_vessels.m
% ROLE:         Remove vessel segments that have stayed under-perfused or collapsed for longer than T_prune, and the nodes they orphan.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721. DOI: 10.1007/s00285-008-0213-z
%                | Used for: pruning rule (Sect. 2.1): a timer runs while WSS < tau_w^crit, resets when WSS recovers,
%                and the segment is removed once the timer exceeds T_prune; blunt-ended and unconnected segments
%                carry no flow and are pruned the same way. Values tau_w^crit, T_prune: Table 3.
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/compute_wall_shear_stress.m (tau), src/vasculature/apply_stress_collapse.m (r_eff)
%   - Downstream Callers:Phase 2 step 2.9 coupling (planned)
%   - Coupled Modules:   src/vasculature/solve_vessel_flow.m (graph it acts on)
%   - Verification Test: tests/unit/test_prune_vessels.m
%
% INPUTS:       vessels graph; tau [m x 1] wall shear stress [Pa] (NaN = unperfused); params.vasc.wss_crit [Pa],
%               params.vasc.T_prune [h], params.time.dt_bio [h]
% OUTPUTS:      vessels with edges.zero_Q_time [h] updated (low-perfusion timer), pruned segments removed, orphaned
%               non-parent nodes removed and node ids renumbered 1..n
% ASSUMPTIONS:  Low perfusion = tau < wss_crit, tau NaN (unperfused) or r_eff = 0 (collapsed). Segments between two
%               parent nodes are never pruned: the parent vessels carry the boundary pressures (model choice, not in [Owen2009]).
% ========================================================================
if numel(tau) ~= numel(vessels.edges.node_a)
    error('prune_vessels:size', 'Need one wall shear stress per segment.');
end
e = vessels.edges;
low = ~(tau(:) >= params.vasc.wss_crit) | e.r_eff == 0;              % NaN tau counts as low
e.zero_Q_time(low) = e.zero_Q_time(low) + params.time.dt_bio;       % Ref: [Owen2009] Sect. 2.1 — timer runs while WSS is low
e.zero_Q_time(~low) = 0;                                              % ... and resets when WSS recovers
parent = vessels.nodes.is_parent(e.node_a) & vessels.nodes.is_parent(e.node_b);
keep = e.zero_Q_time <= params.vasc.T_prune | parent;
for f = fieldnames(e)'
    e.(f{1}) = e.(f{1})(keep, :);
end
used = false(numel(vessels.nodes.id), 1);
used([e.node_a; e.node_b]) = true;
node_keep = used | vessels.nodes.is_parent;
new_id = cumsum(node_keep);
for f = fieldnames(vessels.nodes)'
    vessels.nodes.(f{1}) = vessels.nodes.(f{1})(node_keep, :);
end
vessels.nodes.id = (1:nnz(node_keep))';
vessels.nodes.base = new_id(vessels.nodes.base);    % bases are parent nodes, which are never removed
e.node_a = new_id(e.node_a); e.node_b = new_id(e.node_b);
vessels.edges = e;
end
