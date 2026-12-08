function vessels = relax_vessel_network(vessels, sigma_map, bc_nodes, bc_pressure, params)
%% ========================================================================
% FILE:         src/engine/relax_vessel_network.m
% ROLE:         Iterate stress collapse, blood flow and radius adaptation until the radii reach quasi-steady state.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721. DOI: 10.1007/s00285-008-0213-z
%                | Used for: radii, haematocrit and flows treated as quasi-steady with respect to the other layers;
%                the sequence (flow, radii) is iterated with step eps_t until max |dR/R| < R_reltol (Sect. 2.1, App. A.3)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/engine/step_vasculature.m (stress map, boundary nodes and pressures)
%   - Downstream Callers:tests/science/test_radius_adaptation.m, tests/unit/test_relax_vessel_network.m (not wired into
%                        src/engine/step_vasculature.m: researcher decision 2026-12-02, docs/PHASE2_PLAN.md 2.11b)
%   - Coupled Modules:   src/vasculature/{apply_stress_collapse, solve_vessel_flow, compute_wall_shear_stress,
%                        adapt_vessel_radii}.m
%   - Verification Test: tests/unit/test_relax_vessel_network.m
%
% INPUTS:       vessels graph; sigma_map [Ny x Nx] compressive stress [Pa]; bc_nodes, bc_pressure [Pa];
%               params.vasc.{R_reltol [-], adapt_max_iter [-]}
% OUTPUTS:      vessels with adapted r0, r_eff from stress collapse of the adapted r0, and flows solved on them
% ASSUMPTIONS:  Collapse acts on the adapted structural radius r0 (r_eff = r0 max(0, 1 - sigma/sigma_collapse)).
%               Not converging within adapt_max_iter iterations is an error, not a silent stop.
%
% PARAMETERS & UNITS:
%   - R_reltol: convergence tolerance on max |dr0/r0| per iteration [-] [Owen2009] Table 3
%   - adapt_max_iter: iteration cap [-] [Assumed — numerical guard]
% ========================================================================
for it = 1:params.vasc.adapt_max_iter
    vessels = apply_stress_collapse(vessels, sigma_map, params);
    vessels = solve_vessel_flow(vessels, bc_nodes, bc_pressure, params);
    [vessels, rel] = adapt_vessel_radii(vessels, compute_wall_shear_stress(vessels), params);
    if rel < params.vasc.R_reltol
        vessels = apply_stress_collapse(vessels, sigma_map, params);   % flows consistent with the final radii
        vessels = solve_vessel_flow(vessels, bc_nodes, bc_pressure, params);
        return
    end
end
error('relax_vessel_network:converge', 'Radius adaptation did not converge in %d iterations (last max |dr/r| = %g).', ...
      params.vasc.adapt_max_iter, rel);
end
