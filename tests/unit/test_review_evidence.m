function test_review_evidence()
%% ========================================================================
% FILE:         tests/unit/test_review_evidence.m
% ROLE:         Unit tests for the review-evidence helpers in analysis/.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit tests
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/compute_plateau_sensitivity.m, compute_birth_death_balance.m,
%                        compute_restart_sensitivity.m, compute_oxygen_depths.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   src/metrics/compute_dormant_window.m
%   - Verification Test: (this file)
% ========================================================================
addpath(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'analysis'));
p = default_params();

% Plateau at 0.5 mm, outside the 1-2 mm band, is still found; a stricter threshold gives a shorter one.
t = (0:12:600)'; R = 0.25 + 1e-4 * t;                         % 0.1 um/h everywhere
R(t > 300) = R(t == 300) + 1e-3 * (t(t > 300) - 300);        % then 1 um/h
W = compute_plateau_sensitivity(t, 2 * R, p.gate, [0.05 0.2]);
assert(W(1).duration_h == 0 && W(2).duration_h >= 276 && W(2).t_start_h == 0);
assert(abs(W(2).D_mean_mm - 2 * mean(R(t <= W(2).t_end_h))) < 1e-12 && W(2).D_mean_mm < 1);

% Balance: 24 prolif, 80 necrotic of age 12 h, k_lys 0.03, r_min 0.3 -> tau 80.27 h.
c.state = [ones(24, 1); 2 * ones(5, 1); 3 * ones(80, 1)]; c.age = [zeros(29, 1); 12 * ones(80, 1)];
b = compute_birth_death_balance(c, p);
tau = 2 * log(1 / p.abm.r_min_frac) / p.abm.k_lys;
assert(abs(b.tau_clear_h - tau) < 1e-12 && abs(b.deaths_per_h - 80 / tau) < 1e-12);
assert(abs(b.births_naive_per_h - 24 / p.abm.T_cycle) < 1e-12);
assert(abs(b.births_per_h - (24 - 80 / tau * 12) / p.abm.T_cycle) < 1e-12 && b.age_nec_h == 12);

% Restart: control doubles at 100 h, angiogenesis at 40 h; one never restarts; bad t_ref errors.
tt = (0:10:200)'; Nc = 100 + (tt >= 100) * 200; Na = 100 + (tt >= 40) * 200;
Rs = compute_restart_sensitivity(tt, Nc, tt, Na, [0 10], [1.5 4]);
assert(isequal(Rs(1, :), [0 1.5 100 40 60]) && isequal(Rs(3, :), [10 1.5 100 40 60]));
assert(all(isinf(Rs([2 4], 3))) && all(isinf(Rs([2 4], 4))));
try
    compute_restart_sensitivity(tt, Nc, tt, Na, 5, 1.5); error('no error');
catch e
    assert(strcmp(e.identifier, 'compute_restart_sensitivity:tref'));
end
% Oxygen depths: c = r^2 on a 1 mm disc, R_eff 0.5 -> c < 0.04 inside r < 0.2, c < 0.16 inside r < 0.4.
[X, Y] = meshgrid(((1:100) - 0.5) * 0.01); c = (X - 0.5).^2 + (Y - 0.5).^2; c(c < 0.001) = 1;   % recovered core
d = compute_oxygen_depths(c, 0.01, [0.5 0.5], 0.5, [0.04 0.16 1e-9]);
assert(abs(d(1) - 0.3) <= 0.01 && abs(d(2) - 0.1) <= 0.01 && isnan(d(3)));
fprintf('test_review_evidence: passed\n');
end
