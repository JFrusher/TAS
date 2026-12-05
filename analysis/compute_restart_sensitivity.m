function R = compute_restart_sensitivity(tc, Nc, ta, Na, t_refs, factors)
%% ========================================================================
% FILE:         analysis/compute_restart_sensitivity.m
% ROLE:         Restart time of a control and an angiogenesis run for every reference time and factor.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — sensitivity of the post hoc restart measure (docs/REPORT_REVIEW.md, M8)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<id>/snapshots.mat (history: t, N_prolif, N_hyp, N_nec)
%   - Downstream Callers:analysis/build_review_evidence.m
%   - Coupled Modules:   analysis/plot_angio_switch.m (the recorded measure: t_ref 288 h, factor 1.5)
%   - Verification Test: tests/unit/test_review_evidence.m
%
% INPUTS:       tc, Nc / ta, Na — times [h] and total cells of the control / angiogenesis run;
%               t_refs [h], factors [-]
% OUTPUTS:      R [numel(t_refs)*numel(factors) x 5]: t_ref, factor, restart_control, restart_angio,
%               advance = restart_control - restart_angio [h]; Inf if a run never restarts
% ASSUMPTIONS:  Restart = first sample after t_ref with cells > factor x cells(t_ref), as in
%               analysis/plot_angio_switch.m. Every t_ref must be a sample time of both runs.
% ========================================================================
R = zeros(0, 5);
for tr = t_refs(:)'
    for f = factors(:)'
        rc = first_above(tc, Nc, tr, f); ra = first_above(ta, Na, tr, f);
        R(end + 1, :) = [tr, f, rc, ra, rc - ra]; %#ok<AGROW>
    end
end
end

function r = first_above(t, N, tr, f)
i = find(t == tr);
if numel(i) ~= 1
    error('compute_restart_sensitivity:tref', 'Reference time %g h is not a sample time.', tr);
end
k = find(t > tr & N > f * N(i), 1);
r = Inf;
if ~isempty(k), r = t(k); end
end
