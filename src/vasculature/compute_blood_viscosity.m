function mu = compute_blood_viscosity(r, H, params)
%% ========================================================================
% FILE:         src/vasculature/compute_blood_viscosity.m
% ROLE:         Apparent blood viscosity in a microvessel from its radius and haematocrit (in vivo law).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721. DOI: 10.1007/s00285-008-0213-z
%                | Used for: mu = mu0 * mu_rel(R, H), Eqs. (19)-(21), App. A.3 (R in um)
%   - [Pries1994] Pries, Secomb, Gessner, Sperandio, Gross, Gaehtgens (1994). "Resistance to blood flow in
%                microvessels in vivo." Circ Res 75(5):904-915. DOI: 10.1161/01.RES.75.5.904
%                | Used for: original in vivo viscosity law, Eqs. (5), (9), (10) in D [um]; checked term by term
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m (vasc.mu_plasma)
%   - Downstream Callers:src/vasculature/solve_vessel_flow.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_compute_blood_viscosity.m, tests/science/test_poiseuille_network.m
%
% INPUTS:       r [n x 1] vessel radius [mm]; H [n x 1] or scalar discharge haematocrit [-]; params.vasc.mu_plasma [Pa s]
% OUTPUTS:      mu [n x 1] apparent viscosity [Pa s]
% ASSUMPTIONS:  The law is singular at diameter 1.1 um: a radius at or below 0.55 um is an error.
%               Limits used as checks: H = 0 gives mu_rel = (D/(D-1.1))^2 (plasma, -> 1 for large D);
%               H = 0.45 in large vessels gives mu_rel -> 3.2.
%
% PARAMETERS & UNITS:
%   - mu_plasma: plasma viscosity [Pa s]
% ========================================================================
R = 1e3 * r(:);                                          % radius [um], as in [Owen2009]
if any(R <= 0.55)
    error('compute_blood_viscosity:radius', 'Radius %g um is at or below the 0.55 um singularity of the viscosity law.', min(R));
end
D = 2 * R;
mu45 = 6 * exp(-0.17 * R) + 3.2 - 2.44 * exp(-0.06 * D.^0.645);                       % Ref: [Owen2009], Eq. (19)
w = 1 ./ (1 + 1e-11 * D.^12);
C = (0.8 + exp(-0.15 * R)) .* (-1 + w) + w;                                             % Ref: [Owen2009], Eq. (20)
g = (D ./ (D - 1.1)).^2;
mu_rel = (1 + (mu45 - 1) .* ((1 - H(:)).^C - 1) ./ ((1 - 0.45).^C - 1) .* g) .* g;     % Ref: [Owen2009], Eq. (21)
mu = params.vasc.mu_plasma * mu_rel;
end
