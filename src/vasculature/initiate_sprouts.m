function vessels = initiate_sprouts(vessels, v_field, sigma_map, params)
%% ========================================================================
% FILE:         src/vasculature/initiate_sprouts.m
% ROLE:         Start new angiogenic sprouts from perfused vessel nodes, with VEGF-dependent probability and Delta-Notch spacing.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721. DOI: 10.1007/s00285-008-0213-z
%                | Used for: P_sprout = dt * P_max * V / (V_sprout + V), Eq. (7); radius of exclusion R_ex around each
%                sprout base (Delta-Notch lateral inhibition); P_max = 0.333e-3 /min and R_ex = 5 sites x 40 um (Tables 1, 4)
%   - [Anderson1998] Anderson & Chaplain (1998). Bull Math Biol 60(5):857-899. DOI: 10.1006/bulm.1998.0042
%                | Used for: tip cells lead sprouts up the TAF/VEGF gradient (initial tip direction); not read in full
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/step_vegf_pde.m (v_field), src/vasculature/solve_vessel_flow.m (perfused = finite pressure),
%                        src/vasculature/add_vessel_segment.m
%   - Downstream Callers:Phase 2 step 2.9 coupling (planned)
%   - Coupled Modules:   src/vasculature/apply_stress_collapse.m (same stress map and sigma_collapse)
%   - Verification Test: tests/unit/test_initiate_sprouts.m
%
% INPUTS:       vessels graph; v_field [Ny x Nx] VEGF [-]; sigma_map [Ny x Nx] compressive stress [Pa];
%               params.vasc.{p_sprout [1/h], K_v [-], v_thresh [-], d_notch [mm], r_sprout [mm], sigma_collapse [Pa]},
%               params.time.dt_bio [h], params.domain
% OUTPUTS:      vessels with one new segment (base node -> new tip one grid spacing up the VEGF gradient) per new sprout
% ASSUMPTIONS:  Candidates: perfused (finite pressure), non-tip nodes with v > v_thresh and sigma < sigma_collapse.
%               Spacing: a candidate is rejected within d_notch of any non-parent node (existing sprouts) or of a
%               sprout started earlier in the same step (candidates taken in node order, so the result is
%               deterministic for a given RNG state). Flat VEGF: random initial direction.
%
% PARAMETERS & UNITS:
%   - p_sprout: maximum sprouting rate per node [1/h]; K_v: VEGF half-saturation [-]; v_thresh: VEGF threshold [-]
%   - d_notch: exclusion radius [mm]; r_sprout: radius of a new sprout [mm]
% ========================================================================
q = params.vasc; d = params.domain; nodes = vessels.nodes;
if q.p_sprout == 0, return; end                                          % off: draw no random numbers (Gate 1 bitwise)
px = sub2ind([d.Ny, d.Nx], floor(nodes.pos(:, 2) / d.dy) + 1, floor(nodes.pos(:, 1) / d.dx) + 1);
v = v_field(px);
cand = find(isfinite(nodes.pressure) & ~nodes.is_tip & v > q.v_thresh & sigma_map(px) < q.sigma_collapse);
if isempty(cand), return; end
P = params.time.dt_bio * q.p_sprout * v(cand) ./ (q.K_v + v(cand));   % Ref: [Owen2009], Eq. (7)
hit = cand(rand(numel(cand), 1) < P);
taken = nodes.pos(~nodes.is_parent, :);                                  % existing sprout nodes
[gx, gy] = gradient(v_field, d.dx, d.dy);
for k = hit'
    x = nodes.pos(k, :);
    if ~isempty(taken) && min(sum((taken - x).^2, 2)) < q.d_notch^2      % Ref: [Owen2009] — exclusion radius (Delta-Notch)
        continue;
    end
    g = [gx(px(k)), gy(px(k))];
    if norm(g) > 0, u = g / norm(g); else, th = 2 * pi * rand; u = [cos(th), sin(th)]; end
    [vessels, id] = add_vessel_segment(vessels, k, x + d.dx * u, q.r_sprout);
    taken = [taken; x; vessels.nodes.pos(id, :)]; %#ok<AGROW>
end
end
