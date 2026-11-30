function r = anova_oneway(groups)
%% ========================================================================
% FILE:         analysis/anova_oneway.m
% ROLE:         One-way ANOVA across replicate groups: F statistic, degrees of freedom and p-value.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — standard one-way ANOVA; p = I_{df2/(df2+df1 F)}(df2/2, df1/2) (regularised incomplete beta, base MATLAB betainc)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/summarize_run.m (per-run observables, grouped by parameter level)
%   - Downstream Callers:analysis/build_decision_evidence.m
%   - Coupled Modules:   analysis/seed_stats.m
%   - Verification Test: tests/unit/test_decision_stats.m
%
% INPUTS:       groups — cell array of value vectors, one per level
% OUTPUTS:      r.F, r.df1, r.df2, r.p
% ASSUMPTIONS:  >= 2 groups, >= 1 within-group degree of freedom; equal variances, normal errors.
% ========================================================================
k = numel(groups); n = cellfun(@numel, groups); N = sum(n);
if k < 2 || N - k < 1, error('anova_oneway:input', 'Need >= 2 groups and at least one replicate beyond one per group.'); end
all_x = vertcat(groups{:}); all_x = all_x(:); g = mean(all_x);
ssb = sum(n .* (cellfun(@mean, groups) - g).^2);
ssw = sum(cellfun(@(x) sum((x(:) - mean(x)).^2), groups));
r.df1 = k - 1; r.df2 = N - k;
r.F = (ssb / r.df1) / (ssw / r.df2);
r.p = betainc(r.df2 / (r.df2 + r.df1 * r.F), r.df2 / 2, r.df1 / 2);
end
