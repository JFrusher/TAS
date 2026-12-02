%% ========================================================================
% FILE:         analysis/build_review_evidence.m
% ROLE:         Build the analysis-only evidence asked for by the report review (plateau, balance, restart).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1972] Greenspan, H. P. (1972). "Models for the growth of a solid tumor by diffusion."
%                Stud. Appl. Math. 51(4), 317-340. DOI: 10.1002/sapm1972514317
%                | Used for: plateau as a balance of rim proliferation and core volume loss
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<id>/{snapshots,crash_state}.mat; config/default_params.m
%   - Downstream Callers:report/chapters (figures and numbers); docs/REPORT_REVIEW.md
%   - Coupled Modules:   analysis/compute_plateau_sensitivity.m, compute_birth_death_balance.m,
%                        compute_restart_sensitivity.m, compute_oxygen_depths.m, export_figure.m
%   - Verification Test: tests/unit/test_review_evidence.m
%
% OUTPUTS:      docs/report/review/{plateau_sensitivity.csv, balance.csv, restart_sensitivity.csv, oxygen_depths.csv,
%               plateau_sensitivity.{png,pdf}, balance.{png,pdf}, SUMMARY.md}
% ASSUMPTIONS:  Run lists are the recorded runs of the decision registry (analysis/decision_registry.m).
%               The gamma runs (D2) used the instant void sink; they are kept here only to test whether
%               the gamma ordering survives the threshold, not as final-model evidence.
% ========================================================================
clear;
function N = total(h)
N = ([h.N_prolif] + [h.N_hyp] + [h.N_nec])';
end

function [h, prm, sn] = load_history(root, id)
d = fullfile(root, 'results', 'runs', id);
for name = {'snapshots.mat', 'crash_state.mat'}
    f = fullfile(d, name{1});
    if exist(f, 'file')
        S = load(f, 'results'); h = S.results.history; sn = S.results.snapshots;
        m = jsondecode(fileread(fullfile(d, 'run_manifest.json'))); prm = m.reproducibility.params;
        return;
    end
end
error('build_review_evidence:noData', 'No results file in %s (dvc pull?).', d);
end

root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root, 'analysis')); addpath(genpath(fullfile(root, 'src'))); addpath(fullfile(root, 'config'));
p = default_params(); out = fullfile(root, 'docs', 'report', 'review');
if ~exist(out, 'dir'), mkdir(out); end
thr = [0.1 0.2 0.4];                                                        % dR/dt thresholds [um/h]
avasc = {'35', '20261201T124619Z_cc03351c'; '36', '20261201T124446Z_e3793d6f'; '37', '20261201T124422Z_bc7d7d52';
         '39', '20261201T183355Z_d2d52d56'; '40', '20261201T222016Z_f413a36a'; '41', '20261201T220941Z_de2acf3c';
         '42', '20261201T222211Z_8d272219'};
gam = {'V', '20261130T211903Z_b5e776c2'; 'P', '20261130T185717Z_8115acdb'; 'U', '20261130T211319Z_5df5b019';
       'R', '20261130T185726Z_137120d3'; 'S', '20261130T185544Z_355274eb'; 'X', '20261201T001634Z_1dbd36fd';
       'Y', '20261201T001515Z_49eec00d'; 'T', '20261130T185629Z_37f1fb8b'; 'Z', '20261201T001321Z_1bf9238a';
       '27', '20261201T001438Z_a807d1f6'};
ctl = {'40', '20261201T222016Z_f413a36a'; '41', '20261201T220941Z_de2acf3c'; '42', '20261201T222211Z_8d272219'};
ang = {'43', '20261201T225008Z_d9148ae7'; '44', '20261201T223342Z_995b33ff'; '45', '20261201T223840Z_82b06617'};

%% 1. Plateau without the size band, at three thresholds
fid = fopen(fullfile(out, 'plateau_sensitivity.csv'), 'w');
fprintf(fid, 'run,set,gamma_mm3_per_h,thr_um_per_h,duration_h,t_start_h,t_end_h,D_mean_mm,band_duration_h\n');
runs = [avasc, repmat({'avascular'}, rows(avasc), 1); gam, repmat({'gamma (instant sink)'}, rows(gam), 1)];
G = zeros(0, 3); A = zeros(0, 2);
for i = 1:rows(runs)
    [h, prm] = load_history(root, runs{i, 2});
    t = [h.t]'; D = 2 * [h.R_eff]';
    W = compute_plateau_sensitivity(t, D, p.gate, thr);
    for k = 1:numel(W)
        g = p.gate; g.dRdt_max_um_per_h = thr(k); wb = compute_dormant_window(t, D, g);
        fprintf(fid, '%s,%s,%g,%g,%g,%g,%g,%.4f,%g\n', runs{i, 1}, runs{i, 3}, prm.pde.gamma_tension, ...
            thr(k), W(k).duration_h, W(k).t_start_h, W(k).t_end_h, W(k).D_mean_mm, wb.duration_h);
        if strcmp(runs{i, 3}, 'avascular') && ~strcmp(runs{i, 1}, '39'), A(end + 1, :) = [thr(k), W(k).duration_h]; end
        if ~strcmp(runs{i, 3}, 'avascular'), G(end + 1, :) = [prm.pde.gamma_tension, thr(k), W(k).t_end_h]; end
    end
end
fclose(fid);
f = figure('visible', 'off', 'position', [0 0 1000 380]); c = [0 114 178; 230 159 0; 0 158 115] / 255;
subplot(1, 2, 1); hold on;
for k = 1:numel(thr)
    m = A(:, 1) == thr(k); plot(thr(k) * ones(nnz(m), 1), A(m, 2), 'o', 'color', c(k, :), 'markerfacecolor', c(k, :));
end
set(gca, 'xscale', 'log', 'xtick', thr); xlim([0.07 0.57]); grid on; box on;
xlabel('growth-rate threshold |dR/dt| [\mum/h]'); ylabel('plateau length [h]'); title('avascular controls (6 runs)');
subplot(1, 2, 2); hold on; gv = unique(G(:, 1)); gx = gv; gx(gx == 0) = 1e-5;   % gamma = 0 drawn at 1e-5
for k = 1:numel(thr)
    m = G(:, 2) == thr(k); x = G(m, 1); x(x == 0) = 1e-5;
    plot(x * (1 + 0.08 * (k - 2)), G(m, 3), 'o', 'color', c(k, :), 'markerfacecolor', c(k, :));
end
set(gca, 'xscale', 'log', 'xtick', gx, 'xticklabel', {'0', '3e-5', '1e-4', '3e-4'}); grid on; box on;
xlabel('\gamma [mm^3/h]'); ylabel('end of plateau [h]'); title('\gamma sweep, instant void sink (3 seeds)');
legend(arrayfun(@(x) sprintf('%.1f \\mum/h', x), thr, 'uniformoutput', false), 'location', 'southeast');
export_figure(f, fullfile(out, 'plateau_sensitivity.png'));

%% 2. Birth-death balance through the plateau
fid = fopen(fullfile(out, 'balance.csv'), 'w');
fprintf(fid, 'run,t_h,N_prolif,N_hyp,N_nec,births_naive_per_h,births_per_h,deaths_per_h,age_nec_h\n');
B = zeros(0, 5);
for i = [1 2 3 5 6 7]
    [~, ~, sn] = load_history(root, avasc{i, 2});
    for k = 1:numel(sn)
        cl = sn(k).cells; b = compute_birth_death_balance(cl, p);
        fprintf(fid, '%s,%g,%d,%d,%d,%.3f,%.3f,%.3f,%.3f\n', avasc{i, 1}, sn(k).t, nnz(cl.state == 1), ...
            nnz(cl.state == 2), nnz(cl.state == 3), b.births_naive_per_h, b.births_per_h, b.deaths_per_h, b.age_nec_h);
        if i == 1, B(end + 1, :) = [sn(k).t, b.births_naive_per_h, b.births_per_h, b.deaths_per_h, b.age_nec_h]; end
    end
end
fclose(fid);
f = figure('visible', 'off', 'position', [0 0 620 380]); hold on;
plot(B(:, 1), B(:, 2), '--', 'color', c(1, :), 'linewidth', 1.5);
plot(B(:, 1), B(:, 3), '-o', 'color', c(1, :), 'linewidth', 2, 'markersize', 4);
plot(B(:, 1), B(:, 4), '-s', 'color', c(2, :), 'linewidth', 2, 'markersize', 4);
grid on; box on; xlabel('time [h]'); ylabel('cells per hour');
legend({'N_{prolif}/T_{cycle}', 'births (age lost at death removed)', 'deaths (N_{nec}/\tau_{clear})'}, 'location', 'northwest');
title('run 35: birth and death rates'); ylim([0 max(B(:, 2)) * 1.15]);
export_figure(f, fullfile(out, 'balance.png'));

%% 3. Restart measure: every reference time and factor
fid = fopen(fullfile(out, 'restart_sensitivity.csv'), 'w');
fprintf(fid, 'seed,t_ref_h,factor,restart_control_h,restart_angio_h,advance_h\n');
adv = [];
for s = 1:3
    hc = load_history(root, ctl{s, 2}); ha = load_history(root, ang{s, 2});
    R = compute_restart_sensitivity([hc.t]', total(hc), [ha.t]', total(ha), [240 288 336], [1.25 1.5 2]);
    fprintf(fid, '%d,%g,%g,%g,%g,%g\n', [s * ones(rows(R), 1), R]');
    adv = [adv; R(:, 5)]; %#ok<AGROW>
end
fclose(fid);

%% 4. Oxygen depths below the edge at the plateau (compared with [Grimes2014]: 232 +- 22 um)
fid = fopen(fullfile(out, 'oxygen_depths.csv'), 'w');
fprintf(fid, 'run,t_h,R_eff_mm,depth_c_nec_um,depth_c_hyp_um\n');
Dn = [];
for i = [1 2 3 5 6 7]
    [h, ~, sn] = load_history(root, avasc{i, 2});
    for tq = [384 432 480 528]
        s = sn([sn.t] == tq); Re = h([h.t] == tq).R_eff;
        dd = compute_oxygen_depths(s.c, p.domain.dx, mean(s.cells.pos, 1), Re, [p.abm.c_nec, p.abm.c_hyp]);
        fprintf(fid, '%s,%g,%.4f,%.0f,%.0f\n', avasc{i, 1}, tq, Re, 1e3 * dd);
        Dn(end + 1, :) = 1e3 * dd; %#ok<AGROW>
    end
end
fclose(fid);

%% Summary
fid = fopen(fullfile(out, 'SUMMARY.md'), 'w');
fprintf(fid, '# Review evidence (analysis only)\n\nBuilt by `analysis/build_review_evidence.m` from recorded runs.\n\n');
fprintf(fid, '- Plateau without the size band: see `plateau_sensitivity.csv` (band_duration_h = with the 1-2 mm band).\n');
fprintf(fid, '- Avascular plateau length at 0.1 / 0.2 / 0.4 um/h: %s h (runs 35-37, 40-42).\n', ...
    strjoin(arrayfun(@(x) sprintf('%.0f-%.0f', min(A(A(:, 1) == x, 2)), max(A(A(:, 1) == x, 2))), thr, 'uniformoutput', false), ' / '));
fprintf(fid, '- Birth-death balance (run 35, every snapshot): `balance.csv`.\n');
fprintf(fid, '- Restart advance over t_ref {240, 288, 336} h x factor {1.25, 1.5, 2}, 3 seeds: min %.0f h, median %.0f h, max %.0f h; positive in %d of %d.\n', ...
    min(adv), median(adv), max(adv), nnz(adv > 0), numel(adv));
fprintf(fid, '- Oxygen depth below the edge at 384-528 h (runs 35-37, 40-42, 24 snapshots): below c_nec %.0f-%.0f um (median %.0f; %d of %d snapshots have no ring below c_nec once averaged, as oxygen recovers in the emptied core); below c_hyp %.0f-%.0f um. Grimes2014 diffusion limit: 232 +- 22 um.\n', ...
    min(Dn(:, 1)), max(Dn(:, 1)), median(Dn(~isnan(Dn(:, 1)), 1)), nnz(isnan(Dn(:, 1))), rows(Dn), min(Dn(:, 2)), max(Dn(:, 2)));
fclose(fid);
fprintf('review evidence written to %s\n', out);

