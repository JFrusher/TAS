addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
S = getenv('S'); F = [S '/figs/']; p = default_params(); graphics_toolkit('qt');
set(0, 'defaultaxesfontsize', 12, 'defaultlinelinewidth', 2, 'defaulttextfontsize', 12);
oi = [0 114 178; 230 159 0; 0 158 115; 204 121 167; 86 180 233; 213 94 0] / 255;   % Okabe-Ito
stc = [0 158 115; 230 159 0; 90 90 90] / 255;                                       % prolif, hypox, necrotic
save_fig = @(f, n) print(f, [F n], '-dpng', '-r150');

% ---- 1. Diameter vs time, runs A-D ----------------------------------------
logs = {'run1200.log', 'run1200b.log', 'run1200c.log', 'run1200d.log'};
lab = {'A: area-fraction occlusion', 'B: per-step binary occlusion', 'C: persistent host bed', 'D: + Greenspan inward drift'};
f = figure('visible', 'off', 'position', [0 0 900 560]); hold on;
hb = patch([0 1400 1400 0], [1 1 2 2], [0.88 0.88 0.88], 'edgecolor', 'none');   % band first, under the lines
for i = 1:4
  tok = regexp(fileread([S '/' logs{i}]), 't=\s*(\d+).*?D=([\d.]+)', 'tokens');
  v = cellfun(@(x) str2double(x), vertcat(tok{:}));
  hl(i) = plot(v(:, 1), v(:, 2), '-o', 'color', oi(i, :), 'markersize', 3, 'markerfacecolor', oi(i, :));
end
xlabel('time t [h]'); ylabel('diameter D = 2 R_{eff} [mm]');
legend([hl, hb], [lab, {'Gate 1 band (1-2 mm)'}], 'location', 'northwest'); grid on; xlim([0 1220]);
title('Avascular growth: four model versions (p_{sprout} = 0)'); box on;
save_fig(f, '1_diameter_runs_A-D.png'); close(f);

% ---- 2. Run D: cell counts and growth rate --------------------------------
load([S '/runD_end.mat']);   % s, h
t = [h.t]; D = 2 * [h.R_eff];
f = figure('visible', 'off', 'position', [0 0 1100 450]);
subplot(1, 2, 1); hold on;
plot(t, [h.N_prolif], 'color', stc(1, :)); plot(t, [h.N_hyp], 'color', stc(2, :)); plot(t, [h.N_nec], 'color', stc(3, :));
xlabel('time t [h]'); ylabel('cell count'); legend('proliferative', 'hypoxic', 'necrotic', 'location', 'northwest'); grid on; box on;
title('Run D: cells by state');
subplot(1, 2, 2);
dR = 1e3 * diff(D / 2) ./ diff(t);
plot(t(2:end), movmean(dR, 5), 'color', oi(1, :)); hold on;
plot([0 1200], [0.2 0.2], '--', 'color', oi(6, :));
xlabel('time t [h]'); ylabel('dR_{eff}/dt [\mum/h]  (5-pt mean)'); grid on; box on;
legend('run D', 'SPEC dormant threshold 0.2 \mum/h'); title('Run D: growth rate');
save_fig(f, '2_runD_counts_rate.png'); close(f);

% ---- 3. Run D spatial snapshot ---------------------------------------------
c = s.cells; ctr = mean(c.pos, 1); x = ((1:p.domain.Nx) - 0.5) * p.domain.dx;
win = [ctr(1) - 1.3, ctr(1) + 1.3, ctr(2) - 1.3, ctr(2) + 1.3];
f = figure('visible', 'off', 'position', [0 0 1250 560]);
subplot(1, 2, 1);
imagesc(x, x, s.fields.c); axis xy equal; axis(win); colormap(gca, viridis); cb = colorbar; ylabel(cb, 'O_2  c / c_{blood}  [-]');
hold on; contour(x, x, s.fields.c, [p.abm.c_hyp p.abm.c_hyp], 'w-', 'linewidth', 1.5);
contour(x, x, s.fields.c, [p.abm.c_nec p.abm.c_nec], 'w--', 'linewidth', 1.5);
xlabel('x [mm]'); ylabel('y [mm]'); title('O_2 at t = 1200 h  (solid c_{hyp}, dashed c_{nec})');
subplot(1, 2, 2); hold on;
for st = 3:-1:1
  m = c.state == st; scatter(c.pos(m, 1), c.pos(m, 2), 4, stc(st, :), 'filled');
end
axis equal; axis(win); box on; xlabel('x [mm]'); ylabel('y [mm]');
legend('necrotic', 'hypoxic', 'proliferative', 'location', 'southoutside', 'orientation', 'horizontal');
title(sprintf('Cells at t = 1200 h (N = %d)', size(c.pos, 1)));
save_fig(f, '3_runD_snapshot.png'); close(f);

% ---- 4. Radial profiles vs slab theory --------------------------------------
[X, Y] = meshgrid(x); rg = hypot(X - ctr(1), Y - ctr(2)); rr = hypot(c.pos(:, 1) - ctr(1), c.pos(:, 2) - ctr(2));
e = 0:0.04:1.2; rc = e(1:end-1) + 0.02;
cm = arrayfun(@(a) mean(s.fields.c(rg >= a & rg < a + 0.04)), e(1:end-1));
cnt = zeros(3, numel(rc)); for st = 1:3, cnt(st, :) = histc(rr(c.state == st), e)(1:end-1); end
f = figure('visible', 'off', 'position', [0 0 1100 450]);
subplot(1, 2, 1);
plot(rc, cm, 'color', oi(1, :)); hold on;
plot([0 1.2], p.abm.c_hyp * [1 1], '--', 'color', stc(2, :)); plot([0 1.2], p.abm.c_nec * [1 1], '--', 'color', stc(3, :));
xlabel('distance from centroid r [mm]'); ylabel('azimuthal mean c [-]'); grid on; box on;
legend('O_2', 'c_{hyp}', 'c_{nec}', 'location', 'northwest'); title('Run D: radial O_2 profile');
subplot(1, 2, 2);
b = bar(rc, cnt', 'stacked'); for st = 1:3, set(b(st), 'facecolor', stc(st, :), 'edgecolor', 'none'); end
xlabel('distance from centroid r [mm]'); ylabel('cells per 40 \mum shell'); box on;
legend('proliferative', 'hypoxic', 'necrotic', 'location', 'northwest'); title('Run D: cell states by radius');
save_fig(f, '4_runD_radial_profiles.png'); close(f);

% ---- 5. Edge roughness -----------------------------------------------------
th = atan2(c.pos(:, 2) - ctr(2), c.pos(:, 1) - ctr(1)); bin = min(floor((th + pi) / (2*pi) * 72) + 1, 72);
Re = arrayfun(@(k) prctile(rr(bin == k), 95), 1:72); ang = ((1:72) - 0.5) * 5 - 180;
f = figure('visible', 'off', 'position', [0 0 900 450]);
plot(ang, 1e3 * Re, '-o', 'color', oi(1, :), 'markersize', 3); hold on;
plot([-180 180], 1e3 * mean(Re) * [1 1], '--', 'color', oi(6, :));
xlabel('angle [deg]'); ylabel('edge radius (95th pct) [\mum]'); grid on; box on; xlim([-180 180]);
legend('edge radius', sprintf('mean %.0f \\mum (std %.0f%%)', 1e3 * mean(Re), 100 * std(Re) / mean(Re)));
title('Run D at 1200 h: edge roughness (perimeter 1.18 x circle)');
save_fig(f, '5_runD_edge_roughness.png'); close(f);

% ---- 6. Timer diagnostic ---------------------------------------------------
f = figure('visible', 'off', 'position', [0 0 1100 450]);
names = {'diag_control.log', 'diag_accum.log'}; lg = {'control (timer resets)', 'variant (timer accumulates)'};
for i = 1:2
  tok = regexp(fileread([S '/' names{i}]), 't=\s*(\d+) D=([\d.]+) P=\s*\d+ H=\s*\d+ N=\s*(\d+)', 'tokens');
  v = cellfun(@(z) str2double(z), vertcat(tok{:}));
  subplot(1, 2, 1); hold on; plot(v(:, 1), v(:, 2), '-o', 'color', oi(i, :), 'markersize', 3);
  subplot(1, 2, 2); hold on; plot(v(:, 1), v(:, 3), '-o', 'color', oi(i, :), 'markersize', 3);
end
subplot(1, 2, 1); xlabel('time t [h]'); ylabel('D [mm]'); legend(lg, 'location', 'northwest'); grid on; box on; title('Diagnostic: diameter');
subplot(1, 2, 2); xlabel('time t [h]'); ylabel('necrotic cells'); legend(lg, 'location', 'southeast'); grid on; box on; title('Diagnostic: necrotic count');
save_fig(f, '6_timer_diagnostic.png'); close(f);

% ---- 7. Area budget --------------------------------------------------------
load([S '/budget_end.mat']);   % state, born, lostA, netA
tt = 1200 + (1:numel(born)) * p.time.dt_bio;
f = figure('visible', 'off', 'position', [0 0 900 450]);
plot(tt, 1e3 * movmean(born, 12) / p.time.dt_bio, 'color', stc(1, :)); hold on;
plot(tt, 1e3 * movmean(lostA, 12) / p.time.dt_bio, 'color', stc(3, :));
xlabel('time t [h]'); ylabel('area rate [10^{-3} mm^2/h]  (6 h mean)'); grid on; box on;
legend('born (division)', 'lost (lysis)', 'location', 'southeast');
title(sprintf('Area budget, 48 h after run D: lysis = %.0f%% of births', 100 * sum(lostA) / sum(born)));
save_fig(f, '7_area_budget.png'); close(f);
disp('figures done');
