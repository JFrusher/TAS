%% ========================================================================
% FILE:         tests/unit/test_predict_plateau_size.m
% ROLE:         Unit-test every branch of analysis/predict_plateau_size.m, with the radial O2 solution checked by finite differences.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (rim-core balance of RESEARCH_PLAN 2.2; radial O2 solution of the function header)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/predict_plateau_size.m, config/default_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root, 'analysis'), fullfile(root, 'config'));
p = default_params(); p.pde.k_reg = Inf;
cal = struct('params', p, 'R_mm', 0.50, 'w_mm', 0.33, 'b', 5.2e-3);

%% The reference point returns its own radius, rim width and birth rate
P = predict_plateau_size(p, cal);
assert(abs(P.R_mm - 0.50) < 1e-6 && abs(P.w_mm - 0.33) < 1e-6 && abs(P.b - 5.2e-3) < 1e-9);
assert(abs(P.beta - 0.17^2 / (0.50^2 - 0.17^2)) < 1e-6 && abs(P.D_mm - 2 * P.R_mm) < eps);

%% The radial O2 profile matches a finite-difference solution of the same problem
q = p.pde; N = 8001; L = 4; dr = L / (N - 1); r = (0:N - 1)' * dr;
K = q.D_c / P.ell_mm^2 * (r > P.Rn_mm & r <= P.R_mm) + (q.P_host + q.lambda_c_host) * (r > P.R_mm);
S = q.P_host * q.c_blood * (r > P.R_mm);
rp = r + dr / 2; rm = r - dr / 2;
lo = q.D_c * rm(2:N - 1) ./ (r(2:N - 1) * dr^2); hi = q.D_c * rp(2:N - 1) ./ (r(2:N - 1) * dr^2);
A = sparse(2:N - 1, 1:N - 2, lo, N, N) + sparse(2:N - 1, 3:N, hi, N, N) - sparse(2:N - 1, 2:N - 1, lo + hi, N, N);
A(1, 1) = -4 * q.D_c / dr^2; A(1, 2) = 4 * q.D_c / dr^2;              % symmetry at r = 0
A = A - sparse(1:N, 1:N, K, N, N); A(N, :) = 0; A(N, N) = 1;
rhs = -S; rhs(N) = q.P_host * q.c_blood / (q.P_host + q.lambda_c_host);   % far field: host tissue O2
c = A \ rhs;
assert(abs(interp1(r, c, P.Rn_mm) - p.abm.c_nec) < 2e-3);
assert(abs(interp1(r, c, P.R_mm) - P.c_edge) < 2e-3);
assert(abs(interp1(r, c, P.R_mm - P.x_hyp_mm) - p.abm.c_hyp) < 2e-3);

%% Directions: faster uptake, faster lysis and more apoptosis shrink the plateau; no apoptosis enlarges it
p2 = p; p2.pde.k_uptake_c = 2 * p.pde.k_uptake_c; P2 = predict_plateau_size(p2, cal);
assert(P2.D_mm < P.D_mm && abs(P2.ell_mm - P.ell_mm / sqrt(2)) < 1e-12);
p3 = p; p3.abm.k_lys = 2 * p.abm.k_lys; P3 = predict_plateau_size(p3, cal);
assert(P3.D_mm < P.D_mm && P3.beta < P.beta);
p4 = p; p4.abm.k_apo = 0; P4 = predict_plateau_size(p4, cal);
p5 = p; p5.abm.k_apo = 2 * p.abm.k_apo; P5 = predict_plateau_size(p5, cal);
assert(P4.D_mm > P.D_mm && P5.D_mm < P.D_mm);

%% A disc too small to reach c_nec has no core
p6 = p; p6.abm.k_lys = 1e3; P6 = predict_plateau_size(p6, cal);      % lysis so fast the balance sits near core onset
assert(P6.Rn_mm < 0.05 * P6.R_mm);

%% Errors: bad calibration; host oxygen not above c_hyp; apoptosis above births everywhere
try, predict_plateau_size(p, setfield(cal, 'b', p.abm.k_apo)); error('no error'); catch e, assert(strcmp(e.identifier, 'predict_plateau_size:calibration')); end
p7 = p; p7.pde.P_host = 20;                                           % c_host = 20/120 < c_hyp
try, predict_plateau_size(p7, cal); error('no error'); catch e, assert(strcmp(e.identifier, 'predict_plateau_size:host')); end
p8 = p; p8.abm.k_apo = 1;
try, predict_plateau_size(p8, cal); error('no error'); catch e, assert(strcmp(e.identifier, 'predict_plateau_size:noplateau')); end
fprintf('predict_plateau_size: reference point, finite-difference O2 profile, directions, no-core branch and all three errors pass\n');
