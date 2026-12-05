function tau_e = compute_wss_set_point(P_mmHg)
%% ========================================================================
% FILE:         src/vasculature/compute_wss_set_point.m
% ROLE:         Wall shear stress set point expected at a given intravascular pressure (Pries' sigmoid fit).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Pries2001] Pries, Reglin & Secomb (2001). "Structural adaptation of microvascular networks: functional roles
%                of adaptive responses." Am J Physiol Heart Circ Physiol 281(3):H1015-H1025.
%                DOI: 10.1152/ajpheart.2001.281.3.H1015 | Used for: tau_e(P) = 100 - 86 exp{-5000 [log(log P)]^5.4}
%                (footnote 1 corrects an earlier typo); tau in dyn/cm^2 (Table 1 units of tau_ref)
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721. DOI: 10.1007/s00285-008-0213-z
%                | Used for: the same set point, Eq. (22), inside the haemodynamic stimulus Eq. (2)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/solve_vessel_flow.m (nodal pressures, via adapt_vessel_radii)
%   - Downstream Callers:src/vasculature/adapt_vessel_radii.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_compute_wss_set_point.m
%
% INPUTS:       P_mmHg — intravascular pressure [mmHg], any size
% OUTPUTS:      tau_e — set-point wall shear stress [dyn/cm^2], same size
% ASSUMPTIONS:  log = log10 and P in mmHg. Neither paper states the base or unit; with log10 and mmHg the fit
%               rises from ~17 dyn/cm^2 at 20 mmHg to ~39 at 30 mmHg (a sigmoid over the physiological range, as
%               described), whereas with natural logs it is 100 at every physiological pressure.
%               Defined only for P > 10 mmHg (log10 P > 0); lower pressures are an error, not clipped.
% ========================================================================
if any(~(P_mmHg(:) > 10))
    error('compute_wss_set_point:range', 'Set point needs P > 10 mmHg; got min %g.', min(P_mmHg(:)));
end
tau_e = 100 - 86 * exp(-5000 * log10(log10(P_mmHg)) .^ 5.4);   % Ref: [Pries2001] tau_e(P); [Owen2009] Eq. (22)
end
