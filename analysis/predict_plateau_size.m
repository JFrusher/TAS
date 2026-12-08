function P = predict_plateau_size(params, cal)
%% ========================================================================
% FILE:         analysis/predict_plateau_size.m
% ROLE:         Predict the plateau size of a parameter set from the rim-core balance on a disc, calibrated at one reference point.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1972] Greenspan, H. P. (1972). "Models for the growth of a solid tumor by diffusion." Stud. Appl.
%                Math., 51(4), 317-340. DOI: 10.1002/sapm1972514317 | Used for: plateau as rim births balancing
%                losses (RESEARCH_PLAN 2.2), here with apoptosis in the rim and lysis in the core
%   - None for the radial oxygen solution: this model's own oxygen equation (src/pde/step_oxygen_pde.m) on a disc
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m; analysis/measure_plateau_balance.m (cal: R_mm, w_mm, b at the reference)
%   - Downstream Callers:docs/EXPERIMENT_LOG.md (E5 and E5b hypotheses), E5/E5b evidence
%   - Coupled Modules:   src/pde/step_oxygen_pde.m (linear uptake by viable cells, host bed), src/abm/update_cell_states.m
%                        (cycle speed, c_hyp, c_nec), src/abm/apply_apoptosis.m, src/abm/lyse_necrotic_cells.m
%   - Verification Test: tests/unit/test_predict_plateau_size.m
%
% INPUTS:       params — parameter set to predict (pde.D_c, k_uptake_c, P_host, lambda_c_host, c_blood;
%                        abm.c_nec, c_hyp, K_cyc, k_apo, k_lys)
%               cal    — reference: params, R_mm (plateau radius), w_mm (depth of c_nec below the edge),
%                        b (births per viable cell [1/h]), all measured over the reference plateau
% OUTPUTS:      P — R_mm, D_mm, Rn_mm (core radius), w_mm = R - Rn, x_hyp_mm (depth of c_hyp), c_edge,
%               prolif_frac (rim area with c >= c_hyp), b (births per viable cell [1/h]), beta = Rn^2/(R^2 - Rn^2),
%               ell_mm (O2 length in the rim)
% ASSUMPTIONS:  Disc of radius R: viable rim Rn < r < R takes up O2 linearly (length ell), the dead core none
%               (zero flux and c = c_nec at Rn), host bed outside (supply P_host, uptake lambda_c_host). Viable
%               packing as at the reference, so ell scales as sqrt(D_c/k_uptake_c). Births per viable cell are
%               C <speed> over the rim, speed c/(c + K_cyc) scaled to 1 at c_blood where c >= c_hyp, else 0.
%               Balance: (b - k_apo) A_rim = kappa k_lys A_core (rim births less rim apoptosis = core lysis;
%               the core's debris packing kappa as at the reference). C, kappa and ell come from the reference.
% PARAMETERS & UNITS:
%   - ell_out = sqrt(D_c/(P_host + lambda_c_host)) [mm]; c_host = P_host c_blood/(P_host + lambda_c_host) [-]
% ========================================================================
p0 = cal.params;
R0 = cal.R_mm; Rn0 = cal.R_mm - cal.w_mm;
if cal.w_mm <= 0 || Rn0 <= 0 || cal.b <= p0.abm.k_apo
    error('predict_plateau_size:calibration', 'The calibration needs 0 < w < R and births above apoptosis (b > k_apo).');
end
ell0 = fzero(@(l) getfield(rim(p0, l, R0), 'Rn') - Rn0, [R0 / 200, 10 * R0]); %#ok<GFLD>
C = cal.b / getfield(rim(p0, ell0, R0), 'speed'); %#ok<GFLD>
kappa = (cal.b - p0.abm.k_apo) * (R0^2 - Rn0^2) / (p0.abm.k_lys * Rn0^2);
ell = ell0 * sqrt((params.pde.D_c / params.pde.k_uptake_c) / (p0.pde.D_c / p0.pde.k_uptake_c));
a = params.abm;
F = @(R) balance(rim(params, ell, R), C, kappa, a);
Rg = linspace(0.01, 4, 400); Fg = arrayfun(F, Rg);
i = find(Fg(1:end - 1) > 0 & Fg(2:end) <= 0, 1);
if isempty(i)
    error('predict_plateau_size:noplateau', 'Births never balance apoptosis and core lysis for R in 0.01-4 mm.');
end
R = fzero(F, Rg([i, i + 1]));
Q = rim(params, ell, R);
P = struct('R_mm', R, 'D_mm', 2 * R, 'Rn_mm', Q.Rn, 'w_mm', R - Q.Rn, 'x_hyp_mm', Q.x_hyp, 'c_edge', Q.c_edge, ...
           'prolif_frac', Q.prolif, 'b', C * Q.speed, 'beta', Q.Rn^2 / (R^2 - Q.Rn^2), 'ell_mm', ell);
end

function f = balance(Q, C, kappa, a)
% Net area production: rim births less rim apoptosis, less core lysis (per pi, per viable density).
f = (C * Q.speed - a.k_apo) * (Q.R^2 - Q.Rn^2) - kappa * a.k_lys * Q.Rn^2;   % Ref: [Greenspan1972] balance
end

function Q = rim(params, ell, R)
% Radial O2 on a disc of radius R with linear uptake (length ell) in the viable rim, none in the core, and the
% host bed outside; returns the core radius, edge O2, depth of c_hyp, proliferating fraction and mean speed.
p = params.pde; a = params.abm;
lo = sqrt(p.D_c / (p.P_host + p.lambda_c_host));
ch = p.P_host * p.c_blood / (p.P_host + p.lambda_c_host);
if ch <= a.c_hyp
    error('predict_plateau_size:host', 'Host tissue oxygen %.3f is not above c_hyp: no proliferating rim.', ch);
end
h = lo * besselk(0, R / lo) / besselk(1, R / lo);                      % host side: c_host - c(R) = h c'(R)
x = R / ell;
A = ch / (besseli(0, x) + h / ell * besseli(1, x));                     % no-core solution c = A I0(r/ell)
if A >= a.c_nec
    Q.Rn = 0; cf = @(r) A * besseli(0, r / ell);
else                                                                    % core of radius z ell: c = c_nec, c' = 0 there
    cr = @(r, z) a.c_nec * z * (besseli(0, r / ell) * besselk(1, z) + besselk(0, r / ell) * besseli(1, z));
    dr = @(z) a.c_nec * z / ell * (besseli(1, x) * besselk(1, z) - besselk(1, x) * besseli(1, z));
    z = fzero(@(z) ch - cr(R, z) - h * dr(z), [1e-12, x]);
    Q.Rn = z * ell; cf = @(r) cr(r, z);
end
r = linspace(Q.Rn, R, 2001); c = cf(r);
on = c >= a.c_hyp;
s = on .* c ./ (c + a.K_cyc) * (p.c_blood + a.K_cyc) / p.c_blood;      % Ref: src/abm/update_cell_states.m
Q.R = R; Q.c_edge = c(end);
Q.speed = trapz(r, s .* r) / trapz(r, r);
Q.prolif = trapz(r, on .* r) / trapz(r, r);
Q.x_hyp = 0;                                                            % c rises monotonically from Rn to R
if any(on), Q.x_hyp = R - r(find(on, 1)); end
end
