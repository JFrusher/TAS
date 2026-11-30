function o = summarize_run(run_dir)
%% ========================================================================
% FILE:         analysis/summarize_run.m
% ROLE:         Collect one recorded run's decision observables (dormant window, instability onset, end state) from results/.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — post-processing; observables come from src/metrics (see their headers)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<id>/{run_manifest.json, *.mat}, analysis/load_run_series.m,
%                        src/metrics/compute_dormant_window.m, src/metrics/compute_edge_modes.m
%   - Downstream Callers:analysis/build_decision_evidence.m
%   - Coupled Modules:   analysis/seed_stats.m
%   - Verification Test: tests/unit/test_decision_stats.m
%
% INPUTS:       run_dir — results/runs/<run_id>
% OUTPUTS:      o — run_id, status, seed, gamma [mm^3/h], dx [mm], t [h], D [mm], window (compute_dormant_window),
%               censored (window reaches the last sample), onset_h (first snapshot with max_l A_l > 0.1, l >= 2;
%               NaN if none), l_onset, D_end_mm
% ASSUMPTIONS:  Run written by experiments/run_snapshot_series.m (one .mat holding 'results' and 'params').
% ========================================================================
man = jsondecode(fileread(fullfile(run_dir, 'run_manifest.json')));
mats = dir(fullfile(run_dir, '*.mat'));
P = load(fullfile(run_dir, mats(1).name), 'params'); p = P.params;
s = load_run_series(run_dir);
o.run_id = man.run_id; o.status = man.metrics.status;
o.seed = double(p.seed); o.gamma = p.pde.gamma_tension; o.dx = p.domain.dx;
o.t = s.t(:); o.D = s.D(:);
o.window = compute_dormant_window(o.t, o.D, p.gate);
o.censored = o.window.duration_h > 0 && o.window.t_end_h == o.t(end);   % window still open at the end: duration is a lower bound
o.onset_h = NaN; o.l_onset = NaN;
for k = 1:numel(s.snapshots)
    [A, l] = compute_edge_modes(s.snapshots(k).cells, 12);
    if max(A(2:end)) > 0.1, o.onset_h = s.snapshots(k).t; o.l_onset = l; break; end
end
o.D_end_mm = o.D(end);
end
