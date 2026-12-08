function k = find_perfusion_collapses(n, win, frac, n_min)
%% ========================================================================
% FILE:         analysis/find_perfusion_collapses.m
% ROLE:         Find the onsets of perfusion collapses in a sampled count of perfused sprout segments.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — event detector for the boom-bust chain of decision D13 (docs/EXPERIMENT_LOG.md 2026-12-01 addendum)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   history.N_perfused_sprout_segments from src/metrics/compute_growth_metrics.m
%   - Downstream Callers:analysis/evidence_baseline_boom_bust.m
%   - Coupled Modules:   analysis/plot_boom_bust.m (necrosis waves and cell-count busts of the same chain)
%   - Verification Test: tests/unit/test_find_perfusion_collapses.m
%
% INPUTS:       n — perfused sprout segments per sample [-]; win — look-back in samples (10 x 12 h = 120 h);
%               frac — collapse fraction (0,1); n_min — smallest window maximum that counts as a network [-]
% OUTPUTS:      k — indices of the first sample of each collapse
% ASSUMPTIONS:  A sample is in a collapse when n < frac x the maximum of n over that sample and the win samples
%               before it, and that maximum is >= n_min. The guard is on the maximum, not on n, so a recovery from
%               near zero stays inside the same collapse instead of starting a new one.
% ========================================================================
if ~(frac > 0 && frac < 1)
    error('find_perfusion_collapses:frac', 'frac must lie in (0, 1), got %g.', frac);
end
if ~(win >= 1 && win == round(win))
    error('find_perfusion_collapses:win', 'win must be a positive whole number of samples, got %g.', win);
end
n = n(:)';
mx = arrayfun(@(j) max(n(max(j - win, 1):j)), 1:numel(n));   % maximum over this sample and the win before it
lo = n < frac * mx & mx >= n_min;
k = find(lo & ~[false, lo(1:end - 1)]);
end
