function s = seed_stats(x)
%% ========================================================================
% FILE:         analysis/seed_stats.m
% ROLE:         Summarise replicate values: n, mean, SD and the two-sided 95 % Student-t confidence interval.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — standard statistics; t quantiles t_{0.975,df} from standard tables (df = 1..30)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/summarize_run.m (per-run observables)
%   - Downstream Callers:analysis/build_decision_evidence.m, analysis/plot_seed_replicates.m, analysis/plot_gamma_dose_response.m
%   - Coupled Modules:   analysis/anova_oneway.m
%   - Verification Test: tests/unit/test_decision_stats.m
%
% INPUTS:       x — vector of replicate values (NaN not allowed)
% OUTPUTS:      s.n, s.mean, s.sd, s.ci (1x2); sd and ci are NaN for n = 1 (no spread to estimate)
% ASSUMPTIONS:  Replicates independent and roughly normal (seeds); n <= 31 (table), else error.
% ========================================================================
x = x(:);
if isempty(x) || any(isnan(x)), error('seed_stats:input', 'Need at least one non-NaN value.'); end
t975 = [12.706 4.303 3.182 2.776 2.571 2.447 2.365 2.306 2.262 2.228 2.201 2.179 2.160 2.145 2.131 ...
        2.120 2.110 2.101 2.093 2.086 2.080 2.074 2.069 2.064 2.060 2.056 2.052 2.048 2.045 2.042];
s.n = numel(x); s.mean = mean(x); s.sd = NaN; s.ci = [NaN NaN];
if s.n == 1, return; end
if s.n - 1 > numel(t975), error('seed_stats:tooMany', 'n = %d is beyond the t table (n <= 31).', s.n); end
s.sd = std(x);
h = t975(s.n - 1) * s.sd / sqrt(s.n);
s.ci = s.mean + [-h h];
end
