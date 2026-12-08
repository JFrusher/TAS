%% ========================================================================
% FILE:         analysis/evidence_cooption_dormancy.m
% ROLE:         Test the co-option account of the missing plateau (docs/COOPTION_DORMANCY.md) on the avascular baseline.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None for the tests: docs/COOPTION_DORMANCY.md Eqs. (1)-(4), derived from this model's own equations
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<id>/snapshots.mat of runs 47-51 (results.history, results.snapshots, params)
%   - Downstream Callers:docs/COOPTION_DORMANCY.md (every number in its evidence section)
%   - Coupled Modules:   analysis/predict_interior_oxygen.m, analysis/predict_core_onset.m,
%                        analysis/compute_principal_axis.m, src/abm/project_cells_to_grid.m, src/abm/compute_tumor_masks.m
%   - Verification Test: tests/unit/test_predict_interior_oxygen.m, tests/unit/test_predict_core_onset.m,
%                        tests/unit/test_compute_principal_axis.m
%                        (this script only prints what those functions return on recorded runs)
%
% PARAMETERS & UNITS:
%   - inner margin 0.2 mm (~2 ell_O2) from the tumour edge and 0.3 mm from a parent; uptake box half-width 0.1 mm
%   - core onset observed = first 12 h sample with N_anoxic > 50; front = first 0.05 mm shell < 50 % necrotic
%   - long axis and elongation from the second moments of the enclosed mask [deg from +x, -]
%   - late growth: half-height of the enclosed mask in strips 0.3 mm either side of the parents and of the midline [mm]
% ========================================================================
clear;
root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'analysis'));
ids = {'20261203T091509Z_ce967e80', '20261203T091305Z_ffada043', '20261203T090942Z_70f75a3a', ...
       '20261203T091717Z_e479c2c0', '20261203T104847Z_7ffeb9db'};                 % runs 47-51, seeds 1-5
for i = 1:numel(ids)
    S = load(fullfile(root, 'results', 'runs', ids{i}, 'snapshots.mat'));
    p = S.params; d = p.domain; s = S.results.snapshots; H = S.results.history;
    t = [H.t]; R = [H.R_eff]; ts = [s.t];
    [X, Y] = meshgrid(((1:d.Nx) - 0.5) * d.dx, ((1:d.Ny) - 0.5) * d.dy);
    dpar = min(abs(X - p.vasc.x_parent(1)), abs(X - p.vasc.x_parent(2)));   % distance to the nearer parent [mm]
    fprintf('\nrun %d (seed %d, %s)\n', 46 + i, p.seed, ids{i});

    % (1) Eq. 1: local balance in the deep interior
    for tt = [288 384]
        k = find(ts == tt);
        g = project_cells_to_grid(s(k).cells, p);
        closed = compute_tumor_masks(g.phi_total, p);
        m = round(0.2 / d.dx);
        inner = conv2(double(~closed), ones(2 * m + 1), 'same') == 0 & dpar > 0.3;
        cp = predict_interior_oxygen(g.phi_viable, s(k).host_bed, p, 0.1);
        rel = (s(k).c(inner) - cp(inner)) ./ s(k).c(inner);
        fprintf('  Eq.1 at %d h: %5d px, (c - c_pred)/c median %+.3f, IQR [%+.3f, %+.3f]; <phi_v> %.2f, <h> %.3f\n', ...
                tt, nnz(inner), median(rel), prctile(rel, 25), prctile(rel, 75), mean(g.phi_viable(inner)), mean(s(k).host_bed(inner)));
    end

    % (2) Eq. 3: core onset
    [tstar, hstar] = predict_core_onset(p, mean(g.phi_viable(inner)));         % <phi_v> at 384 h
    ko = find([H.N_anoxic] > 50, 1);
    fprintf('  Eq.3: h* %.3f, t* %.0f h predicted; first N_anoxic > 50 at %g h (D %.2f mm)\n', hstar, tstar, t(ko), 2 * R(ko));

    % (3) Eq. 4: the necrotic front follows the past edge, R_nec(t) = R(t - t*)
    tf = [432 480 528]; rn = zeros(size(tf));
    for j = 1:numel(tf)
        c = s(ts == tf(j)).cells; ctr = mean(c.pos, 1); r = hypot(c.pos(:, 1) - ctr(1), c.pos(:, 2) - ctr(2));
        e = 0:0.05:2; fr = arrayfun(@(a) mean(c.state(r >= a & r < a + 0.05) == 3), e(1:end - 1));
        rn(j) = e(find(fr < 0.5, 1));
    end
    v_front = polyfit(tf, rn, 1)(1) * 1e3; v_pred = (interp1(t, R, tf(end) - tstar) - interp1(t, R, tf(1) - tstar)) / (tf(end) - tf(1)) * 1e3;
    v_edge = (interp1(t, R, tf(end)) - interp1(t, R, tf(1))) / (tf(end) - tf(1)) * 1e3;
    fprintf('  Eq.4 at %s h: R_nec %s mm; R(t - t*) %s mm with t* predicted, %s mm with t* = observed onset\n', ...
            mat2str(tf), mat2str(rn, 3), mat2str(interp1(t, R, tf - tstar), 3), mat2str(interp1(t, R, tf - t(ko)), 3));
    fprintf('        front %.1f um/h, predicted %.1f (edge speed at t - t*), current edge %.1f um/h\n', v_front, v_pred, v_edge);

    % (4) breakup: dominant edge mode and where the surviving rim sits
    M = reshape([H.edge_modes], 12, []);                    % rows l = 1..12 (src/metrics/compute_edge_modes.m)
    kb = find(t >= 432 & max(M(2:end, :), [], 1) > 0.1, 1); [~, l] = max(M(2:end, kb));   % l = 1 is a translation
    fprintf('  breakup: first A_l > 0.1 (l >= 2) after 432 h at %g h, dominant l = %d; max to 720 h: A_2 %.2f, odd l = 3, 5, 7 %.2f\n', ...
            t(kb), l + 1, max(M(2, t >= 432 & t <= 720)), max(max(M([3 5 7], t >= 432 & t <= 720))));
    live = [H.N_prolif] + [H.N_hyp]; D = 2 * R;
    [mx, im] = max(live .* (t <= 576)); ia = find(t > t(im) & t <= 768); [mn, j] = min(live(ia)); jn = ia(j);
    fprintf('  live cells peak %d at %g h (D %.2f mm), fall %.0f %% to %d at %g h (D %.2f mm); D %.2f mm at 768 h\n', ...
            mx, t(im), D(im), 100 * (1 - mn / mx), mn, t(jn), D(jn), D(t == 768));
    k = find(ts == 672); c = s(k).cells;
    g = project_cells_to_grid(c, p); [~, enc] = compute_tumor_masks(g.phi_total, p);
    pro = c.state == 1; near = min(abs(c.pos(:, 1) - p.vasc.x_parent(1)), abs(c.pos(:, 1) - p.vasc.x_parent(2))) < 0.4;
    fprintf('  672 h: %.0f %% of proliferating cells within 0.4 mm of a parent (%.0f %% of tumour area); O2 median %.2f there vs %.2f > 0.6 mm away\n', ...
            100 * mean(near(pro)), 100 * mean(dpar(enc) < 0.4), median(s(k).c(enc & dpar < 0.2)), median(s(k).c(enc & dpar > 0.6)));
    ta = [432 576 624 672 720 960 1200]; ax = zeros(size(ta)); el = ax;   % the parents lie along x from the centre
    for j = 1:numel(ta)
        g = project_cells_to_grid(s(ts == ta(j)).cells, p); [~, enc] = compute_tumor_masks(g.phi_total, p);
        [ax(j), el(j)] = compute_principal_axis([X(enc), Y(enc)]);
    end
    fprintf('  long axis of the tumour at %s h: %s deg from x, elongation %s\n', mat2str(ta), mat2str(ax, 2), mat2str(el, 2));

    % (5) after the breakup: does the tumour extend along the parents, between them (midline) or across them?
    hy = @(m) (max(Y(m)) - min(Y(m))) / 2;                   % half-height of a mask [mm]
    tl = [576 960 1200]; hp = zeros(size(tl)); hm = hp; wx = hp; fresh = hp;
    for j = 1:numel(tl)
        c = s(ts == tl(j)).cells; hb = s(ts == tl(j)).host_bed;
        g = project_cells_to_grid(c, p); [~, enc] = compute_tumor_masks(g.phi_total, p);
        hp(j) = hy(enc & dpar < 0.3); hm(j) = hy(enc & abs(X - d.Lx / 2) < 0.3); wx(j) = max(X(enc)) - min(X(enc));
        far = c.state ~= 3 & min(abs(c.pos(:, 1) - p.vasc.x_parent(1)), abs(c.pos(:, 1) - p.vasc.x_parent(2))) > 0.6;
        fresh(j) = 100 * mean(hb(sub2ind(size(hb), floor(c.pos(far, 2) / d.dy) + 1, floor(c.pos(far, 1) / d.dx) + 1)) > hstar);
    end
    fprintf('  at %s h: half-height within 0.3 mm of a parent %s mm, of the midline %s mm; x-extent %s mm; %% of live cells > 0.6 mm from a parent on h > h*: %s\n', ...
            mat2str(tl), mat2str(hp, 3), mat2str(hm, 3), mat2str(wx, 3), mat2str(fresh, 2));

    % (6) the two candidate plateau conditions: time to reach R_p (runs 40-42 plateau) and g (centre to parent)
    g_mm = min(abs(p.vasc.x_parent - d.Lx / 2)); Rp = 1.117 / 2;
    tp = t(find(R >= Rp, 1)); tg = t(find(R >= g_mm, 1));
    fprintf('  R reaches R_p = %.2f mm at %g h, g = %.1f mm at %g h -> k_reg critical 1/%.0f h (R_p), 1/%.0f h (g)\n', ...
            Rp, tp, g_mm, tg, tp / log(1 / hstar), tg / log(1 / hstar));
end
