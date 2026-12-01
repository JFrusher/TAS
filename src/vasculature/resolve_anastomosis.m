function vessels = resolve_anastomosis(vessels, params)
%% ========================================================================
% FILE:         src/vasculature/resolve_anastomosis.m
% ROLE:         Fuse every sprout tip that has reached another vessel or sprout node, closing a loop that can carry flow.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721. DOI: 10.1007/s00285-008-0213-z
%                | Used for: "A tip cell establishes a connection by moving to a lattice site also occupied by a sprout
%                (possibly itself) or by a vessel"; connected sprouts join the perfusable network (Sect. 2.2). Lattice 40 um.
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/migrate_tips.m (tip positions)
%   - Downstream Callers:Phase 2 step 2.9 coupling (planned); src/vasculature/solve_vessel_flow.m then sees the new loop
%   - Coupled Modules:   src/vasculature/add_vessel_segment.m (same edge layout)
%   - Verification Test: tests/unit/test_resolve_anastomosis.m, tests/science/test_anastomosis_perfusion.m
%
% INPUTS:       vessels graph (nodes.base); params.vasc.r_anast [mm], params.vasc.r_sprout [mm], params.vasc.d_notch [mm]
% OUTPUTS:      vessels with, for each fusing tip, one new edge (tip -> nearest node within r_anast) and the tip flag
%               cleared; a tip that fuses into another tip clears that tip's flag too
% ASSUMPTIONS:  Off-lattice "same site": the nearest node within r_anast = half of Owen's 40 um lattice spacing.
%               The tip's own predecessor (the node its last segment grew from) is excluded; older nodes of its own
%               sprout are allowed ("possibly itself"). A tip within d_notch of its own base node does not fuse:
%               off-lattice, the first random steps (~57 um) otherwise re-fuse 1 in 5 sprouts straight back onto
%               their origin vessel (20-seed test, 2026-12-01; my interpretation, not in [Owen2009]).
%               Tips handled in node order (deterministic).
%
% PARAMETERS & UNITS:
%   - r_anast: capture radius [mm]
% ========================================================================
q = params.vasc;
for t = find(vessels.nodes.is_tip)'
    if ~vessels.nodes.is_tip(t), continue; end                % already fused this step as a target
    if sum((vessels.nodes.pos(t, :) - vessels.nodes.pos(vessels.nodes.base(t), :)).^2) < q.d_notch^2
        continue;                                             % still within d_notch of its own base: no fusion yet
    end
    e = vessels.edges;
    pred = [e.node_a(e.node_b == t); e.node_b(e.node_a == t)];
    d2 = sum((vessels.nodes.pos - vessels.nodes.pos(t, :)).^2, 2);
    d2([t; pred]) = Inf;
    [m, j] = min(d2);
    if m < q.r_anast^2                                       % Ref: [Owen2009] Sect. 2.2 — tip reaches an occupied site
        n = numel(e.node_a) + 1;
        e.node_a(n, 1) = t; e.node_b(n, 1) = j; e.r0(n, 1) = q.r_sprout; e.r_eff(n, 1) = q.r_sprout;
        e.Q(n, 1) = NaN; e.zero_Q_time(n, 1) = 0; e.age(n, 1) = 0; e.stress_load(n, 1) = 0;
        vessels.edges = e;
        vessels.nodes.is_tip([t; j]) = false;
    end
end
end
