function fit = fit_switch_collapse(X, dt)
%% ========================================================================
% FILE:         analysis/fit_switch_collapse.m
% ROLE:         Fit the predicted switch-delay law dt = a/X + b and report how much variance the collapse removes.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — the law is this model's own prediction (docs/RESEARCH_PLAN.md 4.2): first-sprout time ~ 1/X,
%     X = Pi_VEGF*exp(−g/ell_V), plus a travel-time floor b
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/collect_sweep_results.m (X_switch, dt_switch_h)
%   - Downstream Callers:analysis/plot_scaling_collapse.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_fit_switch_collapse.m
%
% INPUTS:       X [-], dt [h] — vectors; only finite dt > 0 with X > 0 are used (no restart = censored, left out)
% OUTPUTS:      fit.a [h], fit.b [h] (least squares in 1/X), fit.quality = 1 − var(residual)/var(dt) [-],
%               fit.n — points used, fit.supported = quality >= 0.8 (RESEARCH_PLAN 4.4)
% ASSUMPTIONS:  Linear least squares on dt against 1/X. Needs at least 3 usable points.
% ========================================================================
X = X(:); dt = dt(:);
ok = isfinite(dt) & dt > 0 & X > 0;
if nnz(ok) < 3
    error('fit_switch_collapse:few', 'Need at least 3 restarted runs with X > 0, got %d.', nnz(ok));
end
q = [1 ./ X(ok), ones(nnz(ok), 1)] \ dt(ok);
res = dt(ok) - [1 ./ X(ok), ones(nnz(ok), 1)] * q;
fit = struct('a', q(1), 'b', q(2), 'quality', 1 - var(res) / var(dt(ok)), 'n', nnz(ok));
fit.supported = fit.quality >= 0.8;
end
