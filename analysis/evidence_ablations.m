%% ========================================================================
% FILE:         analysis/evidence_ablations.m
% ROLE:         Test the registered ablation hypotheses A1-A6 (runs 57-80) on the recorded runs and print the evidence.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None: tests of this model's own registered hypotheses (docs/EXPERIMENT_LOG.md, entry of 2026-12-02)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/sweeps/ablations_8mm_{avascular,vascular}/r<NN>.log (job -> run_id, once recorded);
%                        results/runs/<id>/{snapshots.mat, run_manifest.json} of runs 47-56 (reference) and 57-80
%   - Downstream Callers:docs/EXPERIMENT_LOG.md (evidence of the ablation entry), report chapters 4 and 6
%   - Coupled Modules:   src/metrics/compute_dormant_window.m, analysis/compute_plateau_sensitivity.m,
%                        src/metrics/classify_switch_regime.m, analysis/first_perfused_sprout_inside.m,
%                        analysis/compute_principal_axis.m
%   - Verification Test: the tests of those functions (this script only prints what they return on recorded runs)
%
% PARAMETERS & UNITS:
%   - test rule (registered): mean over seeds 1-3 of (ablation - seed-matched reference) has the predicted sign and
%     exceeds 2 SD of that metric over the reference seeds (baseline: 5 seeds; 69-71: 3 seeds)
%   - plateau: band-free, |dR/dt| < 0.2 um/h for >= 200 h (researcher decision 2026-12-04); the registered gate
%     (also D in 1-2 mm, compute_dormant_window) is reported beside it [um/h, h, mm]
%   - core onset: first 12 h sample with N_anoxic > 50 [h]; t_ref = 408 h (params.regime) for restart and label
%   - fingering onset: first sample after the core onset with an edge mode A_l > 0.1, l >= 2 [h]
%   - sprout count at 600 h: perfused and total sprout segments in the 12 h history (nodes exist only every 48 h)
% ========================================================================
clear;
root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'analysis'));
rd = @(id) fullfile(root, 'results', 'runs', id);
base_av = {'20261203T091509Z_ce967e80', '20261203T091305Z_ffada043', '20261203T090942Z_70f75a3a', ...
           '20261203T091717Z_e479c2c0', '20261203T104847Z_7ffeb9db'};             % runs 47-51, seeds 1-5
base_va = {'20261203T113705Z_b1867f4d', '20261203T113955Z_670d8d55', '20261203T115101Z_44fb62ae', ...
           '20261203T163911Z_776d38da', '20261203T172031Z_e7d322a1'};             % runs 52-56, seeds 1-5
% groups: label, first run number, sweep, arm, reference ('base' = baseline, 'A3' = runs 69-71)
G = {'A3', 69, 'ablations_8mm_avascular', 'av', 'base'; 'A1', 57, 'ablations_8mm_avascular', 'av', 'A3';
     'A2', 63, 'ablations_8mm_avascular', 'av', 'A3'; 'A4', 72, 'ablations_8mm_vascular', 'va', 'base';
     'A5', 75, 'ablations_8mm_vascular', 'va', 'base'; 'A6', 78, 'ablations_8mm_vascular', 'va', 'base';
     'A1v', 60, 'ablations_8mm_vascular', 'va', 'base'; 'A2v', 66, 'ablations_8mm_vascular', 'va', 'base'};

% ---- every run: the per-run metrics, in one struct array per group (row 1: reference runs) -------------------
M = struct();
for i = 0:size(G, 1)
    if i == 0, names = {'base_av', 'base_va'}; lists = {base_av, base_va};
    else
        ids = cell(1, 3);
        for s = 1:3
            f = fullfile(root, 'results', 'sweeps', G{i, 3}, sprintf('r%d.log', G{i, 2} + s - 1));
            if exist(f, 'file')
                tok = regexp(fileread(f), 'run (\d{8}T\d{6}Z_[0-9a-f]{8}):', 'tokens', 'once');
                if ~isempty(tok), ids{s} = tok{1}; end
            end
        end
        names = G(i, 1); lists = {ids};
    end
    for j = 1:numel(names)
        R = struct('id', {}, 'seed', {}, 'onset', {}, 'gate', {}, 'W', {}, 'nbelow', {}, 'finger', {}, 'axis', {}, ...
                   'tp', {}, 'live600', {}, 'seg600', {}, 'reg', {}, 'h', {}, 'edge', {}, 'runtime', {}, 'D', {}, 't', {}, 'live', {});
        for k = 1:numel(lists{j})
            id = lists{j}{k};
            if isempty(id), continue; end
            S = load(fullfile(rd(id), 'snapshots.mat')); H = S.results.history; p = S.params; s = S.results.snapshots;
            p.regime.t_ref_h = 408;                              % frozen 2026-12-03; runs 47-56 recorded the earlier 288 h
            man = jsondecode(fileread(fullfile(rd(id), 'run_manifest.json')));
            t = [H.t]'; D = 2 * [H.R_eff]'; live = [H.N_prolif] + [H.N_hyp];
            ko = find([H.N_anoxic] > 50, 1);
            W = compute_plateau_sensitivity(t, D, p.gate, [0.1 0.2 0.4]);
            inw = t >= W(2).t_start_h & t <= W(2).t_end_h;
            Mo = reshape([H.edge_modes], numel(H(1).edge_modes), []);   % rows l = 1..12; l = 1 is a translation
            kf = find(t' > t(ko) & max(Mo(2:end, :), [], 1) > 0.1, 1); tf = NaN; lf = NaN;
            if ~isempty(kf), tf = t(kf); [~, lf] = max(Mo(2:end, kf)); lf = lf + 1; end
            g = project_cells_to_grid(s(end).cells, p); [~, enc] = compute_tumor_masks(g.phi_total, p);
            [X, Y] = meshgrid(((1:p.domain.Nx) - 0.5) * p.domain.dx, ((1:p.domain.Ny) - 0.5) * p.domain.dy);
            [ang, el] = compute_principal_axis([X(enc), Y(enc)]);
            tp = NaN; if p.vasc.p_sprout > 0, tp = first_perfused_sprout_inside(s, p); end
            edge = min(arrayfun(@(q) min([q.cells.pos(:); p.domain.Lx - q.cells.pos(:, 1); p.domain.Ly - q.cells.pos(:, 2)]), s));
            R(end + 1) = struct('id', id, 'seed', double(p.seed), 'onset', t(ko), 'gate', compute_dormant_window(t, D, p.gate), ...
                'W', W, 'nbelow', [nnz(inw & D < 1), nnz(inw)], 'finger', [tf, lf], ...
                'axis', [ang, el], 'tp', tp, 'live600', live(t == 600), ...
                'seg600', [H(t == 600).N_perfused_sprout_segments, H(t == 600).N_sprout_segments], ...
                'reg', classify_switch_regime(H, p), 'h', H(end), 'edge', edge, 'runtime', man.runtime_sec, ...
                'D', D, 't', t, 'live', live); %#ok<SAGROW>
        end
        M.(names{j}) = R;
    end
end

% ---- per-run lines --------------------------------------------------------------------------------------------
for i = 0:size(G, 1)
    if i == 0, fn = {'base_av', 'base_va'}; else, fn = G(i, 1); end
    for j = 1:numel(fn)
        R = M.(fn{j});
        fprintf('\n%s: %d run(s) recorded\n', fn{j}, numel(R));
        for r = R
            W2 = r.W(2);
            fprintf('  seed %d %s (%.0f s): core onset %g h; registered window %d (%g h, D %.3f mm); band-free 0.1/0.2/0.4 um/h: %g/%g/%g h\n', ...
                    r.seed, r.id, r.runtime, r.onset, r.gate.passes, r.gate.duration_h, r.gate.D_mean_mm, r.W(1).duration_h, W2.duration_h, r.W(3).duration_h);
            fprintf('     0.2 um/h plateau %g-%g h at D %.3f mm (%d of %d samples below 1.000 mm); fingering (A_l > 0.1) at %g h, l = %g; long axis at 1200 h %.0f deg, elongation %.2f\n', ...
                    W2.t_start_h, W2.t_end_h, W2.D_mean_mm, r.nbelow(1), r.nbelow(2), r.finger(1), r.finger(2), r.axis(1), r.axis(2));
            fprintf('     D at 408 / 600 / 1200 h: %s mm; live at 600 / 1200 h: %d / %d; perfused sprout node inside at %g h; sprout segments at 600 h %d perfused of %d\n', ...
                    mat2str(r.D(ismember(r.t, [408 600 1200]))', 3), r.live600, r.live(end), r.tp, r.seg600(1), r.seg600(2));
            fprintf('     t_ref 408 h: N_ref %d, restart %g h, %d crashes, %s; at 1200 h shed %d, born %d, died %d, lysed %d, modes l = 2-4 %s; closest cell to the domain edge %.2f mm\n', ...
                    r.reg.N_ref, r.reg.t_restart_h, r.reg.n_crashes, r.reg.label, r.h.N_shed, r.h.n_born, r.h.n_died, r.h.n_removed, ...
                    mat2str(r.h.edge_modes(2:4), 2), r.edge);
        end
    end
end

% ---- registered tests ------------------------------------------------------------------------------------------
fprintf('\nRegistered tests (mean of seed-matched differences against 2 SD of the reference seeds)\n');
metric = {'onset', @(r) r.onset, 'core onset [h]'; 'plateau', @(r) r.W(2).D_mean_mm, 'band-free plateau D [mm]'; ...
          'tp', @(r) r.tp, 'first perfused sprout node inside [h]'; 'live600', @(r) r.live600, 'live cells at 600 h'; ...
          'seg600', @(r) r.seg600(2), 'sprout segments at 600 h'};
tests = {'A3', 'onset', -1; 'A1', 'plateau', +1; 'A2', 'plateau', +1; 'A4', 'tp', -1; 'A5', 'live600', +1; ...
         'A6', 'tp', -1; 'A6', 'seg600', +1; 'A1v', 'tp', 0; 'A1v', 'live600', 0; 'A2v', 'tp', 0; 'A2v', 'live600', 0};
for k = 1:size(tests, 1)
    a = M.(tests{k, 1}); gi = find(strcmp(G(:, 1), tests{k, 1})); mi = find(strcmp(metric(:, 1), tests{k, 2}));
    f = metric{mi, 2};
    if numel(a) < 3, fprintf('  %s, %s: pending (%d of 3 runs recorded)\n', tests{k, 1}, metric{mi, 3}, numel(a)); continue; end
    switch G{gi, 5}
        case 'base', ref = M.(['base_' G{gi, 4}]);
        case 'A3', ref = M.A3;
    end
    rv = arrayfun(f, ref); sd = std(rv);
    dv = arrayfun(@(r) f(r) - f(ref([ref.seed] == r.seed)), a);
    verdict = 'reported (no predicted direction)';
    if tests{k, 3} ~= 0
        if sign(mean(dv)) == tests{k, 3} && abs(mean(dv)) > 2 * sd, verdict = 'SUPPORTED';
        elseif sign(mean(dv)) == -tests{k, 3}, verdict = 'REFUTED (opposite sign)';
        else, verdict = 'REFUTED (within 2 SD)'; end
    end
    fprintf('  %s, %s: ablation %s vs reference %s; differences %s, mean %+.4g against 2 SD %.4g -> %s\n', tests{k, 1}, ...
            metric{mi, 3}, mat2str(arrayfun(f, a), 4), mat2str(rv, 4), mat2str(dv, 4), mean(dv), 2 * sd, verdict);
end
if numel(M.A3) == 3
    fprintf('  A3, registered window count: %d of 3 seeds pass the gate (needs >= 2); band-free 0.2 um/h plateau >= 200 h on %d of 3\n', ...
            sum(arrayfun(@(r) r.gate.passes, M.A3)), sum(arrayfun(@(r) r.W(2).duration_h >= 200, M.A3)));
end
