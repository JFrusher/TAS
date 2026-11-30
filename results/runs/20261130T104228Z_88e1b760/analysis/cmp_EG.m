S = getenv('S'); graphics_toolkit('qt'); set(0, 'defaultaxesfontsize', 12, 'defaultlinelinewidth', 2);
oi = [0 114 178; 230 159 0; 0 158 115; 204 121 167; 86 180 233; 213 94 0] / 255;
E = load([S '/snaps_runE.mat']); G = load('/home/user/TAS/results/runs/20261130T104228Z_88e1b760/snapshots.mat');
hE = E.hist; hG = G.results.history';
f = figure('visible', 'off', 'position', [0 0 1300 420]);
subplot(1, 3, 1); hold on; patch([0 1250 1250 0], [1 1 2 2], [0.9 0.9 0.9], 'edgecolor', 'none');
a = plot([hE.t], 2*[hE.R_eff], 'color', oi(4,:)); b = plot([hG.t], 2*[hG.R_eff], 'color', oi(3,:));
xlabel('t [h]'); ylabel('D [mm]'); legend([a b], 'E: lysis-only drift', 'G: void-closing drift', 'location', 'southeast'); grid on; box on; title('diameter'); xlim([0 1200]); ylim([0 2]);
mE = load([S '/snap_metrics_E.mat']); mG = load([S '/snap_metrics.mat']);
subplot(1, 3, 2); plot(mE.T, 1e3*mE.cav, '-o', 'color', oi(4,:), 'markersize', 3); hold on; plot(mG.T, 1e3*mG.cav, '-o', 'color', oi(3,:), 'markersize', 3);
xlabel('t [h]'); ylabel('cavity radius [\mum]'); legend('E', 'G', 'location', 'northwest'); grid on; box on; title('central cavity');
subplot(1, 3, 3); plot(mE.T, mE.rough, '-o', 'color', oi(4,:), 'markersize', 3); hold on; plot(mG.T, mG.rough, '-o', 'color', oi(3,:), 'markersize', 3);
xlabel('t [h]'); ylabel('std(R_{edge}) / mean'); legend('E', 'G', 'location', 'northwest'); grid on; box on; title('edge roughness');
print(f, [S '/figs_runG/10_runE_vs_runG.png'], '-dpng', '-r150'); close(f); disp ok
