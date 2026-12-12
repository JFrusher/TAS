%% ========================================================================
% FILE:         analysis/evidence_e4.m
% ROLE:         Test the registered convergence hypotheses E4-1 to E4-3 (runs 145-165) and print the evidence.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None: tests of this model's own registered hypotheses (docs/EXPERIMENT_LOG.md, entry of 2026-12-05, E4)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/sweeps/e4_convergence/r<NN>.log (job -> run_id);
%                        results/runs/<id>/{snapshots.mat, run_manifest.json} of runs 145-165
%   - Downstream Callers:docs/EXPERIMENT_LOG.md (evidence of the E4 entry)
%   - Coupled Modules:   analysis/compute_plateau_sensitivity.m, src/metrics/classify_switch_regime.m,
%                        analysis/evidence_ablations.m (same plateau and fingering definitions; source of the
%                        A3 reference values), analysis/evidence_baseline_switch.m (source of the 52-54 values)
%   - Verification Test: the tests of those functions (this script only prints what they return on recorded runs)
%
% PARAMETERS & UNITS:
%   - plateau: band-free, |dR/dt| < 0.2 um/h for >= 200 h (decision 2026-12-04) [um/h, h]; plateau D [mm]
%   - fingering onset: first sample after the core onset (N_anoxic > 50) with an edge mode A_l > 0.1, l >= 2 [h]
%   - t_ref = 408 h (params.regime); restart = first sample with cells > restart_factor x N(t_ref) [h]
%   - reference values: the snapshots of the default runs (A3 69-71, baseline 52-54) are on the OneDrive DVC
%     remote, not here, so their values are taken from their recorded evidence in docs/EXPERIMENT_LOG.md:
%     A3 plateau D 1.001 / 0.997 / 1.000 mm and fingering 768 / 720 / 888 h (seeds 1-3, evidence_ablations.m);
%     baseline 52-54 labels VASCULAR_BREAKOUT / ABORTED_OSCILLATORY x2, restart 516-528 h (per seed not logged)
%   - pass rules (registered): E4-1 |seed-mean D(default) - D(finest)| <= 2 % of D(finest);
%     E4-2 |seed-mean onset(default) - onset(finest)| <= 48 h; E4-3 label matches on >= 2 of 3 seeds and
%     restart within 48 h of the baseline
% ========================================================================
clear;
root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'analysis'));
A3_D = [1.001 0.997 1.000]; A3_finger = [768 720 888];                           % default level, seeds 1-3
base_label = {'VASCULAR_BREAKOUT', 'ABORTED_OSCILLATORY', 'ABORTED_OSCILLATORY'}; base_restart = [516 528];
% rows: factor, level, first run number (seeds 1-3 follow)
L = {'dx', '10 um', 145; 'dx', '40 um', 148; 'dt_bio', '0.25 h', 151; 'dt_bio', '1.0 h', 154; ...
     'n_mech_iter', '5', 157; 'n_mech_iter', '20', 160; 'dx (vascular)', '10 um', 163};

M = cell(size(L, 1), 1);
for i = 1:size(L, 1)
    R = struct('seed', {}, 'D', {}, 'dur', {}, 'finger', {}, 'l', {}, 'onset', {}, 'reg', {}, 'runtime', {}, 'Dend', {});
    for s = 1:3
        f = fullfile(root, 'results', 'sweeps', 'e4_convergence', sprintf('r%d.log', L{i, 3} + s - 1));
        tok = regexp(fileread(f), 'run (\d{8}T\d{6}Z_[0-9a-f]{8}):', 'tokens', 'once');
        if isempty(tok), error('evidence_e4:unrecorded', 'Run %d has no recorded run_id in %s.', L{i, 3} + s - 1, f); end
        rd = fullfile(root, 'results', 'runs', tok{1});
        S = load(fullfile(rd, 'snapshots.mat')); H = S.results.history; p = S.params;
        man = jsondecode(fileread(fullfile(rd, 'run_manifest.json')));
        t = [H.t]'; D = 2 * [H.R_eff]';
        ko = find([H.N_anoxic] > 50, 1);
        W = compute_plateau_sensitivity(t, D, p.gate, 0.2);
        Mo = reshape([H.edge_modes], numel(H(1).edge_modes), []);              % rows l = 1..12; l = 1 is a translation
        kf = find(t' > t(ko) & max(Mo(2:end, :), [], 1) > 0.1, 1); tf = NaN; lf = NaN;
        if ~isempty(kf), tf = t(kf); [~, lf] = max(Mo(2:end, kf)); lf = lf + 1; end
        R(s) = struct('seed', double(p.seed), 'D', W.D_mean_mm, 'dur', W.duration_h, 'finger', tf, 'l', lf, ...
                      'onset', t(ko), 'reg', classify_switch_regime(H, p), 'runtime', man.runtime_sec, 'Dend', D(end));
        fprintf('%s %s seed %d %s (%.0f s): core onset %g h; plateau %g h (%g-%g h) at D %.4f mm; fingering %g h (l = %g); D(1200) %.3f mm; t_ref %g h: restart %g h, %d crashes, %s\n', ...
                L{i, 1}, L{i, 2}, R(s).seed, tok{1}, R(s).runtime, R(s).onset, W.duration_h, W.t_start_h, W.t_end_h, W.D_mean_mm, ...
                tf, lf, D(end), p.regime.t_ref_h, R(s).reg.t_restart_h, R(s).reg.n_crashes, R(s).reg.label);
    end
    M{i} = R;
end

fprintf('\nRegistered tests\n');
verdict = {'REFUTED', 'SUPPORTED'};
fin = @(fac) M{find(strcmp(L(:, 1), fac) & ismember(L(:, 2), {'10 um', '0.25 h', '20'}))};
for fac = {'dx', 'dt_bio', 'n_mech_iter'}
    F = fin(fac{1}); dF = mean([F.D]); dd = mean(A3_D);
    fprintf('  E4-1, %s: default %.4f mm vs finest %.4f mm, %+.2f %% (needs within 2 %%) -> %s\n', fac{1}, dd, dF, ...
            100 * (dd - dF) / dF, verdict{1 + (abs(dd - dF) <= 0.02 * dF)});
    oF = mean([F.finger]); od = mean(A3_finger);
    fprintf('  E4-2, %s: default %.0f h vs finest %.0f h, %+.0f h (needs within 48 h) -> %s\n', fac{1}, od, oF, od - oF, ...
            verdict{1 + (abs(od - oF) <= 48)});
end
V = M{end};
nm = sum(arrayfun(@(r) strcmp(r.reg.label, base_label{r.seed}), V));
rs = arrayfun(@(r) r.reg.t_restart_h, V);
fprintf('  E4-3: labels %s vs baseline %s: %d of 3 match (needs >= 2); restart %s h vs baseline %d-%d h\n', ...
        strjoin(arrayfun(@(r) r.reg.label, V, 'UniformOutput', false), ', '), strjoin(base_label, ', '), nm, ...
        mat2str(rs), base_restart(1), base_restart(2));
fprintf('     restart within 48 h of every baseline seed on %d of 3 (bounds %d-%d h)\n', ...
        sum(rs >= base_restart(2) - 48 & rs <= base_restart(1) + 48), base_restart(2) - 48, base_restart(1) + 48);

