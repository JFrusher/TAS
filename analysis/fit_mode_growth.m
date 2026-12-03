function [a, eps0] = fit_mode_growth(t, A, window_h)
%% ========================================================================
% FILE:         analysis/fit_mode_growth.m
% ROLE:         Fit the exponential growth rate of each edge mode amplitude over a time window.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — log-linear least squares (docs/STABILITY_THEORY.md, step 2)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   history edge_modes (src/metrics/compute_growth_metrics.m via compute_edge_modes.m)
%   - Downstream Callers:analysis/predict_edge_instability.m (a_l), researcher scripts
%   - Coupled Modules:   analysis/plot_edge_modes.m
%   - Verification Test: tests/unit/test_fit_mode_growth.m
%
% INPUTS:       t [1 x nt] times [h]; A [nt x L] relative amplitudes (rows = samples, column j = mode l = j+1);
%               window_h [t0 t1] [h] — fit window, e.g. 48–96 h after the necrotic core forms
% OUTPUTS:      a [L x 1] growth rates [1/h] (slope of ln A); eps0 [L x 1] fitted amplitude at t0 [-]
% ASSUMPTIONS:  Needs >= 3 samples in the window and A > 0 there (an amplitude of 0 has no logarithm: error).
% ========================================================================
k = t >= window_h(1) & t <= window_h(2);
if nnz(k) < 3
    error('fit_mode_growth:window', 'Fewer than 3 samples in [%g, %g] h.', window_h(1), window_h(2));
end
Ak = A(k, :);
if any(Ak(:) <= 0)
    error('fit_mode_growth:zero', 'A mode amplitude is zero in the window.');
end
B = [t(k)' - window_h(1), ones(nnz(k), 1)] \ log(Ak);         % ln A = a (t - t0) + ln eps0
a = B(1, :)'; eps0 = exp(B(2, :))';
end
