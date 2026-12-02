function [vessels, rel] = adapt_vessel_radii(vessels, tau, params)
%% ========================================================================
% FILE:         src/vasculature/adapt_vessel_radii.m
% ROLE:         One pseudo-time step of structural radius adaptation to haemodynamic and metabolic stimuli.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721. DOI: 10.1007/s00285-008-0213-z
%                | Used for: R(t + eps_t) = R + eps_t R (S_h + S_m - k_s), Eq. (1), conducted stimuli S_d, S_u
%                neglected as in the paper; S_h = log(tau_w + tau_ref) - k_p log tau(P), Eq. (2);
%                S_m = k_m log(Q_ref / (Q H) + 1), Eq. (3) with k_m^V = 0; R_MIN <= R <= R_MAX; Table 3 values
%   - [Pries2001] Pries, Reglin & Secomb (2001). Am J Physiol Heart Circ Physiol 281(3):H1015-H1025.
%                DOI: 10.1152/ajpheart.2001.281.3.H1015 | Used for: origin of the stimulus forms; tau in dyn/cm^2
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/solve_vessel_flow.m (Q, pressures), compute_wall_shear_stress.m (tau)
%   - Downstream Callers:src/engine/relax_vessel_network.m
%   - Coupled Modules:   src/vasculature/compute_wss_set_point.m (tau(P)), apply_stress_collapse.m (r_eff from r0)
%   - Verification Test: tests/unit/test_adapt_vessel_radii.m, tests/science/test_radius_adaptation.m
%
% INPUTS:       vessels graph (edges.r0 [mm], r_eff [mm], Q [mm^3/s]; nodes.pressure [Pa]); tau [m x 1] wall shear
%               stress [Pa]; params.vasc.{k_s, k_p, k_m [1/s], tau_ref [dyn/cm^2], Q_ref [mm^3/s], eps_adapt [s],
%               r_min, r_max [mm], H_in [-], Q_perfused [mm^3/s]}
% OUTPUTS:      vessels with edges.r0 updated (structural radius; r_eff is set by the caller via stress collapse);
%               rel — largest |dr0/r0| over adapted segments (0 if none)
% ASSUMPTIONS:  Only segments that carry flow (|Q| > Q_perfused, r_eff > 0) adapt: S_m is infinite at Q = 0, and
%               Owen does not state the case (researcher decision 2026-12-02). Parents adapt like sprouts
%               (researcher decision 2026-12-02). log = log10 (Pries' convention). Segment pressure = mean of
%               its two nodes. H = H_in in every segment (symmetric splitting, as in solve_vessel_flow).
%
% PARAMETERS & UNITS:
%   - k_s, k_p, k_m: shrinking tendency and pressure / metabolic sensitivities [1/s] [Owen2009] Table 3
%   - tau_ref [dyn/cm^2], Q_ref [mm^3/s], eps_adapt [s], r_max [mm]: [Owen2009] Table 3
% ========================================================================
q = params.vasc; e = vessels.edges;
on = abs(e.Q) > q.Q_perfused & e.r_eff > 0;
rel = 0;
if ~any(on), return; end
P = (vessels.nodes.pressure(e.node_a(on)) + vessels.nodes.pressure(e.node_b(on))) / 2 / 133.322;   % [mmHg]
Sh = log10(10 * tau(on) + q.tau_ref) - q.k_p * log10(compute_wss_set_point(P));   % Ref: [Owen2009] Eq. (2); 1 Pa = 10 dyn/cm^2
Sm = q.k_m * log10(q.Q_ref ./ (abs(e.Q(on)) * q.H_in) + 1);                        % Ref: [Owen2009] Eq. (3)
r = e.r0(on) .* (1 + q.eps_adapt * (Sh + Sm - q.k_s));                             % Ref: [Owen2009] Eq. (1)
r = min(max(r, q.r_min), q.r_max);                                                 % Ref: [Owen2009] R_MIN <= R <= R_MAX
rel = max(abs(r ./ e.r0(on) - 1));
vessels.edges.r0(on) = r;
end
