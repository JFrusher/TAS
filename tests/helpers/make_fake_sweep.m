function make_fake_sweep(root, sweep, specs)
%% ========================================================================
% FILE:         tests/helpers/make_fake_sweep.m
% ROLE:         Test fixture: write a minimal recorded sweep (job logs + run data) with hand-built histories.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — test fixture
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m
%   - Downstream Callers:tests/unit/test_collect_sweep_results.m, test_plot_phase_diagram.m, test_plot_scaling_collapse.m
%   - Coupled Modules:   analysis/collect_sweep_results.m (reads what this writes)
%   - Verification Test: (fixture)
%
% INPUTS:       root — temporary repository root; sweep — sweep name; specs — struct array: name, p_sprout,
%               x_parent [1x2] mm, restart_h (Inf = none), perfused (logical), crashed (logical)
% ========================================================================
sd = fullfile(root, 'results', 'sweeps', sweep); mkdir(sd);
t = 0:12:600;
for k = 1:numel(specs)
    s = specs(k); params = default_params(); params.vasc.p_sprout = s.p_sprout; params.vasc.x_parent = s.x_parent;
    params.regime.t_ref_h = 288;                                % pinned: the histories below are laid out around 288 h
    N = 1000 * ones(size(t)); N(t >= s.restart_h) = 3000;
    h = struct('t', num2cell(t), 'N_prolif', num2cell(N), 'N_hyp', 0, 'N_nec', 0, 'R_eff', 0.5, ...
               'N_perfused_sprout_segments', double(s.perfused));
    id = sprintf('20261202T0000%02dZ_%08x', k, k);
    rd = fullfile(root, 'results', 'runs', id); mkdir(rd);
    results = struct('history', h); %#ok<NASGU>
    fn = 'snapshots.mat'; if s.crashed, fn = 'crash_state.mat'; end
    save(fullfile(rd, fn), 'results', 'params');
    fid = fopen(fullfile(sd, [s.name '.log']), 'w'); fprintf(fid, '== LAUNCH\nrun %s: D = 1 mm\nNEXT: done\n', id); fclose(fid);
end
fid = fopen(fullfile(sd, 'unrecorded.log'), 'w'); fprintf(fid, '== LAUNCH\n'); fclose(fid);
end
