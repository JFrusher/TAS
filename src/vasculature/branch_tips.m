function vessels = branch_tips(vessels, v_field, params)
%% ========================================================================
% FILE:         src/vasculature/branch_tips.m
% ROLE:         Branch mature sprout tips: a tip older than T_branch may start a second tip beside it.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Anderson1998] Anderson & Chaplain (1998). "Continuous and discrete mathematical models of tumor-induced
%                angiogenesis." Bull Math Biol 60(5):857-899. DOI: 10.1006/bulm.1998.0042
%                | Used for: Sect. 4.1 branching rules — only tips branch; the sprout must be older than the branching
%                age psi = 0.5 (0.75 days = 18 h); no branching into space occupied by another sprout; branching
%                probability rises with TAF (Fig. 10). Their P_b is per (unstated) time step, so the rate is assumed.
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721. DOI: 10.1007/s00285-008-0213-z
%                | Used for: VEGF dependence v / (K_v + v), Eq. (7) form, shared with initiate_sprouts.m
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/step_vegf_pde.m (v_field), src/vasculature/add_vessel_segment.m (edges.age, is_tip)
%   - Downstream Callers:src/engine/step_vasculature.m
%   - Coupled Modules:   src/vasculature/initiate_sprouts.m (same VEGF dependence), migrate_tips.m (moves both tips)
%   - Verification Test: tests/unit/test_branch_tips.m
%
% INPUTS:       vessels graph; v_field [Ny x Nx] VEGF [-];
%               params.vasc.{k_branch [1/h], T_branch [h], K_v [-], r_sprout [mm], r_anast [mm]}, params.time.dt_bio [h],
%               params.domain
% OUTPUTS:      vessels with, per branching tip, a new segment from the tip to a new tip one grid spacing away at right
%               angles to its last segment (random side); the old tip stays a tip.
% ASSUMPTIONS:  Sprout age of a tip = age of the oldest segment on the unbranched path back from it, stopping at a
%               branch point, a parent node or another tip (one that has branched but not yet moved); a tip that has
%               just branched is age 0. Space: the new tip must lie inside the domain and farther than r_anast from every node but
%               its tip ([Anderson1998] condition 2). Their condition 3 (endothelial density) has no counterpart here.
%               No tips or k_branch = 0: no random numbers are drawn.
%
% PARAMETERS & UNITS:
%   - k_branch: branching rate of a mature tip at saturating VEGF [1/h] [Assumed — Phase Sweep Range]
%   - T_branch: branching age psi [h] [Anderson1998]; r_anast: capture radius, used as the space test [mm]
% ========================================================================
q = params.vasc; d = params.domain; nodes = vessels.nodes; e = vessels.edges;
tips = find(nodes.is_tip);
if isempty(tips) || q.k_branch == 0, return; end
n = numel(nodes.id);
deg = accumarray([e.node_a; e.node_b], 1, [n, 1]);
mature = false(size(tips));
for k = 1:numel(tips)
    cur = tips(k); prev = 0;
    if deg(cur) ~= 1, continue; end                                       % just branched: a new sprout
    while true
        j = find((e.node_a == cur | e.node_b == cur) & (1:numel(e.node_a))' ~= prev, 1);
        if e.age(j) >= q.T_branch, mature(k) = true; break; end           % Ref: [Anderson1998] Sect. 4.1, condition 1
        cur = e.node_a(j) + e.node_b(j) - cur; prev = j;
        if nodes.is_parent(cur) || deg(cur) ~= 2 || nodes.is_tip(cur), break; end   % base, branch point, or a tip that just branched
    end
end
tips = tips(mature);
if isempty(tips), return; end
px = sub2ind([d.Ny, d.Nx], floor(nodes.pos(tips, 2) / d.dy) + 1, floor(nodes.pos(tips, 1) / d.dx) + 1);
v = v_field(px);
P = params.time.dt_bio * q.k_branch * v ./ (q.K_v + v);                  % Ref: [Anderson1998] Fig. 10 (rises with TAF); [Owen2009] Eq. (7) form
hit = tips(rand(numel(tips), 1) < P);
for t = hit'
    j = find(e.node_a == t | e.node_b == t, 1); u = nodes.pos(t, :) - nodes.pos(e.node_a(j) + e.node_b(j) - t, :);
    y = nodes.pos(t, :) + d.dx * sign(rand - 0.5) * [-u(2), u(1)] / norm(u);   % sideways, so it cannot land on its own stem
    others = vessels.nodes.pos([1:t - 1, t + 1:end], :);
    room = all(y > 0) && y(1) < d.Lx && y(2) < d.Ly && min(sum((others - y).^2, 2)) > q.r_anast^2;   % Ref: [Anderson1998] Sect. 4.1, condition 2
    if room
        vessels = add_vessel_segment(vessels, t, y, q.r_sprout);
        vessels.nodes.is_tip(t) = true;                                   % the old tip keeps growing
    end
end
end
