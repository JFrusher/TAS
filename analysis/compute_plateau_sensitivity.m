function W = compute_plateau_sensitivity(t, D, gate, thresholds)
%% ========================================================================
% FILE:         analysis/compute_plateau_sensitivity.m
% ROLE:         Measure the plateau of one growth curve at several growth-rate thresholds, with no size band.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — measurement sensitivity analysis (docs/REPORT_REVIEW.md, M1 and M3)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/load_run_series.m (t, D); config/default_params.m (gate)
%   - Downstream Callers:analysis/build_review_evidence.m
%   - Coupled Modules:   src/metrics/compute_dormant_window.m (does the detection)
%   - Verification Test: tests/unit/test_review_evidence.m
%
% INPUTS:       t [K x 1] h; D [K x 1] mm; gate (params.gate); thresholds [1 x M] um/h
% OUTPUTS:      W [M x 1] struct: thr_um_per_h, duration_h, t_start_h, t_end_h, D_mean_mm
% ASSUMPTIONS:  The size band is removed (D_band_mm = [0 Inf]), so a plateau at any size counts.
% ========================================================================
gate.D_band_mm = [0 Inf];
W = struct('thr_um_per_h', {}, 'duration_h', {}, 't_start_h', {}, 't_end_h', {}, 'D_mean_mm', {});
for k = 1:numel(thresholds)
    gate.dRdt_max_um_per_h = thresholds(k);
    w = compute_dormant_window(t, D, gate);
    W(k, 1) = struct('thr_um_per_h', thresholds(k), 'duration_h', w.duration_h, ...
        't_start_h', w.t_start_h, 't_end_h', w.t_end_h, 'D_mean_mm', w.D_mean_mm);
end
end
