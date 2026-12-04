function pts = collect_sweep_results(root, sweep_name)
%% ========================================================================
% FILE:         analysis/collect_sweep_results.m
% ROLE:         Gather every recorded run of a sweep into one table of groups, gap, regime and switch delay.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — data adapter (docs/RESEARCH_PLAN.md 4.2, 4.4)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/sweeps/<sweep>/<job>.log (run_id), results/runs/<run_id>/{snapshots.mat|crash_state.mat}
%                        (results.history, params), src/metrics/{classify_switch_regime, compute_dimensionless_groups}.m
%   - Downstream Callers:analysis/plot_phase_diagram.m, analysis/plot_scaling_collapse.m (via the researcher)
%   - Coupled Modules:   experiments/run_phase_sweep.m (writes the job logs)
%   - Verification Test: tests/unit/test_collect_sweep_results.m
%
% INPUTS:       root — repository; sweep_name — folder under results/sweeps/
% OUTPUTS:      pts — struct array, one per recorded job: name, run_id, params, regime (classify_switch_regime
%               output), groups (compute_dimensionless_groups output), R_ref [mm] (R_eff at t_ref),
%               gap_mm (nearest parent distance from the domain centre minus R_ref), dt_switch_h (t_restart − t_ref,
%               Inf if no restart), X_switch = Pi_VEGF*exp(−gap/ell_V) [-], crashed (logical)
% ASSUMPTIONS:  The tumour starts at the domain centre (init_tumor_spheroid). Jobs without a recorded run are
%               skipped with a warning. A crashed run is classified on the samples it has (censored).
% ========================================================================
sd = fullfile(root, 'results', 'sweeps', sweep_name);
logs = dir(fullfile(sd, '*.log'));
if isempty(logs)
    error('collect_sweep_results:empty', 'No job logs in %s.', sd);
end
pts = struct('name', {}, 'run_id', {}, 'params', {}, 'regime', {}, 'groups', {}, 'R_ref', {}, ...
             'gap_mm', {}, 'dt_switch_h', {}, 'X_switch', {}, 'crashed', {});
for k = 1:numel(logs)
    tok = regexp(fileread(fullfile(sd, logs(k).name)), 'run (\d{8}T\d{6}Z_[0-9a-f]{8})', 'tokens', 'once');
    if isempty(tok)
        warning('collect_sweep_results:unrecorded', 'Job %s has no recorded run; skipped.', logs(k).name);
        continue;
    end
    rd = fullfile(root, 'results', 'runs', tok{1});
    f = fullfile(rd, 'snapshots.mat'); crashed = ~exist(f, 'file');
    if crashed, f = fullfile(rd, 'crash_state.mat'); end
    S = load(f, 'results', 'params'); h = S.results.history; p = S.params;
    r = classify_switch_regime(h, p);
    g = compute_dimensionless_groups(p);
    R_ref = h([h.t] == p.regime.t_ref_h).R_eff;
    gap = min(abs(p.vasc.x_parent - p.domain.Lx / 2)) - R_ref;
    [~, name] = fileparts(logs(k).name);
    pts(end + 1) = struct('name', name, 'run_id', tok{1}, 'params', p, 'regime', r, 'groups', g, 'R_ref', R_ref, ...
        'gap_mm', gap, 'dt_switch_h', r.t_restart_h - p.regime.t_ref_h, ...
        'X_switch', g.Pi_VEGF * exp(-gap / g.ell_V), 'crashed', crashed); %#ok<AGROW>
end
end
