function r = classify_switch_regime(h, params)
%% ========================================================================
% FILE:         src/metrics/classify_switch_regime.m
% ROLE:         Assign one regime label to a run's history from cell counts and perfused sprouts (RESEARCH_PLAN 4.4).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — observable classification; thresholds are researcher decisions D12 (restart), D13 (crash) and
%     RESEARCH_PLAN 4.4 (breakout factor, crash count), frozen from the baseline runs before Map A.
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/metrics/compute_growth_metrics.m (history samples), config/default_params.m (params.regime)
%   - Downstream Callers:experiments/run_phase_sweep.m (planned), analysis/plot_phase_diagram.m (planned)
%   - Coupled Modules:   src/metrics/compute_dimensionless_groups.m; analysis/compute_restart_sensitivity.m
%                        (same restart rule), analysis/plot_boom_bust.m (same crash rule)
%   - Verification Test: tests/unit/test_classify_switch_regime.m
%
% INPUTS:       h — history struct array (t, N_prolif, N_hyp, N_nec, N_perfused_sprout_segments); params.regime
% OUTPUTS:      r.label — 'DORMANT_PLATEAU' (no perfused sprout, no restart), 'AVASCULAR_RESTART' (restart
%               without perfused sprouts: the boundary instability), 'ABORTED_OSCILLATORY' (perfused sprouts, but
%               >= min_crashes crashes or cells not held above breakout_factor x N_ref), 'VASCULAR_BREAKOUT';
%               r.N_ref [-], r.t_restart_h [h] (Inf if none), r.n_crashes [-], r.perfused [logical]
% ASSUMPTIONS:  Cells = N_prolif + N_hyp + N_nec. A history ending early (edge contact) is classified on the
%               samples it has (censored end point). t_ref_h must be a sample time.
% PARAMETERS & UNITS:
%   - t_ref_h [h], restart_factor, breakout_factor, crash_frac [-], min_crashes [-]
% ========================================================================
g = params.regime;
t = [h.t]; N = [h.N_prolif] + [h.N_hyp] + [h.N_nec];
i = find(t == g.t_ref_h);
if numel(i) ~= 1
    error('classify_switch_regime:tref', 'Reference time %g h is not a sample time.', g.t_ref_h);
end
r.N_ref = N(i);
k = find(t > g.t_ref_h & N > g.restart_factor * r.N_ref, 1);
r.t_restart_h = Inf;
if ~isempty(k), r.t_restart_h = t(k); end
fall = [false, N(2:end) < (1 - g.crash_frac) * N(1:end - 1)];
r.n_crashes = nnz(fall & ~[false, fall(1:end - 1)]);         % one crash per run of falling samples (D13)
r.perfused = any([h.N_perfused_sprout_segments] > 0);
held = N(end) > g.breakout_factor * r.N_ref;                  % above 2x N_ref at the end (or at edge contact)
if ~r.perfused
    labels = {'DORMANT_PLATEAU', 'AVASCULAR_RESTART'};
    r.label = labels{1 + isfinite(r.t_restart_h)};
elseif isfinite(r.t_restart_h) && held && r.n_crashes < g.min_crashes
    r.label = 'VASCULAR_BREAKOUT';
else
    r.label = 'ABORTED_OSCILLATORY';
end
end
