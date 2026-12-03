function w = compute_dormant_window(t, D, gate)
%% ========================================================================
% FILE:         src/metrics/compute_dormant_window.m
% ROLE:         Find the longest dormant window of a growth curve: diameter in band and growth rate below the limit.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Folkman1971] Folkman (1971). NEJM 285(21):1182-1186. DOI: 10.1056/NEJM197111182852108
%                | Used for: avascular dormancy at ~1-2 mm (Gate 1 band)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   history (t [h], D = 2 R_eff [mm]) from src/metrics/compute_growth_metrics.m;
%                        config/default_params.m (params.gate)
%   - Downstream Callers:analysis/evidence_baseline_switch.m, analysis/compute_plateau_sensitivity.m,
%                        analysis/summarize_run.m, analysis/build_review_evidence.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_compute_dormant_window.m
%
% INPUTS:       t [K x 1] h; D [K x 1] mm; gate.D_band_mm [1 x 2], gate.dRdt_max_um_per_h,
%               gate.min_dormant_h, gate.slope_halfwidth_h
% OUTPUTS:      w.duration_h, w.t_start_h, w.t_end_h, w.D_mean_mm (NaN if none),
%               w.passes (duration >= min_dormant_h)
% ASSUMPTIONS:  dR/dt at each sample = slope of a least-squares line through the samples
%               within +-slope_halfwidth_h (at least 3). Gate 1 was redefined from "plateau at
%               t_end" to a dormant window (researcher decision 2026-11-30, docs/EXPERIMENT_LOG.md),
%               since the edge later destabilises in every model version.
% ========================================================================
t = t(:); D = D(:);
rate = nan(size(t));
for k = 1:numel(t)
    m = abs(t - t(k)) <= gate.slope_halfwidth_h;
    if nnz(m) >= 3
        q = polyfit(t(m), D(m) / 2, 1);
        rate(k) = 1e3 * q(1);                             % dR/dt [um/h]
    end
end
ok = D >= gate.D_band_mm(1) & D <= gate.D_band_mm(2) & abs(rate) < gate.dRdt_max_um_per_h;
w = struct('duration_h', 0, 't_start_h', NaN, 't_end_h', NaN, 'D_mean_mm', NaN, 'passes', false);
edges = diff([0; ok; 0]);
starts = find(edges == 1); stops = find(edges == -1) - 1;
for k = 1:numel(starts)
    dur = t(stops(k)) - t(starts(k));
    if dur > w.duration_h || (isnan(w.t_start_h) && dur == 0)
        w.duration_h = dur; w.t_start_h = t(starts(k)); w.t_end_h = t(stops(k));
        w.D_mean_mm = mean(D(starts(k):stops(k)));
    end
end
w.passes = w.duration_h >= gate.min_dormant_h;
end
