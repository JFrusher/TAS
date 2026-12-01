addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
S = getenv('S'); load([S '/snaps.mat']); p = default_params(); graphics_toolkit('qt');
d = p.domain; n = numel(snaps);
T = [snaps.t]; per = zeros(1, n); rough = per; vdepth = per; pdepth = per; cav = per; cprol = per; Rm = per;
for i = 1:n
  c = snaps(i).cells; ctr = mean(c.pos, 1); dd = c.pos - ctr; rr = hypot(dd(:,1), dd(:,2));
  bin = min(floor((atan2(dd(:,2), dd(:,1)) + pi) / (2*pi) * 72) + 1, 72);
  Re = zeros(72, 1); for b = 1:72, Re(b) = prctile(rr(bin == b), 95); end
  a = ((1:73)' - 0.5) * 2*pi/72 - pi; Rc = [Re; Re(1)];
  per(i) = sum(hypot(diff(Rc .* cos(a)), diff(Rc .* sin(a)))) / (2*pi*mean(Re));
  rough(i) = std(Re) / mean(Re); Rm(i) = mean(Re);
  depth = Re(bin) - rr;
  vdepth(i) = prctile(depth(c.state < 3), 90); pdepth(i) = prctile(depth(c.state == 1), 90);
  cav(i) = prctile(rr, 1);
  idx = sub2ind([d.Ny d.Nx], floor(c.pos(:,2)/d.dy) + 1, floor(c.pos(:,1)/d.dx) + 1);
  cprol(i) = mean(snaps(i).c(idx(c.state == 1)));
end
th = [hist.t]; Rh = [hist.R_eff]; dR = 1e3 * diff(Rh) ./ diff(th); dRs = movmean(dR, 5); tm = th(2:end);
dRsnap = interp1(tm, dRs, T);
printf('   t     dR/dt   D     perim  rough  vband  pband  cavity  c@prolif   H/(P+H)\n');
for i = 1:n
  k = find(th == T(i)); hf = hist(k).N_hyp / (hist(k).N_hyp + hist(k).N_prolif);
  printf('%5.0f  %5.2f  %5.3f  %5.2f  %5.2f  %5.0f  %5.0f  %6.0f   %5.3f    %5.2f\n', T(i), dRsnap(i), 2*Rh(k), per(i), rough(i), 1e3*vdepth(i), 1e3*pdepth(i), 1e3*cav(i), cprol(i), hf);
end
save([S '/snap_metrics.mat'], 'T', 'per', 'rough', 'vdepth', 'pdepth', 'cav', 'cprol', 'Rm', 'th', 'Rh', 'tm', 'dRs');

oi = [0 114 178; 230 159 0; 0 158 115; 204 121 167; 86 180 233; 213 94 0] / 255;
set(0, 'defaultaxesfontsize', 12, 'defaultlinelinewidth', 2);
f = figure('visible', 'off', 'position', [0 0 1200 800]);
subplot(2, 2, 1); plot(tm, dRs, 'color', oi(1,:)); hold on; plot([0 1200], [0.2 0.2], '--', 'color', oi(6,:));
xlabel('t [h]'); ylabel('dR_{eff}/dt [\mum/h]'); title('growth rate (5-pt mean)'); grid on; box on;
subplot(2, 2, 2); plot(T, per, '-o', 'color', oi(4,:), 'markersize', 4); hold on; plot(T, 1 + rough, '-s', 'color', oi(2,:), 'markersize', 4);
xlabel('t [h]'); ylabel('[-]'); legend('perimeter / circle', '1 + std(R_{edge})/mean', 'location', 'northwest'); title('edge shape'); grid on; box on;
subplot(2, 2, 3); plot(T, 1e3 * vdepth, '-o', 'color', oi(2,:), 'markersize', 4); hold on; plot(T, 1e3 * pdepth, '-o', 'color', oi(3,:), 'markersize', 4);
plot(T, 1e3 * cav, '-o', 'color', [0.35 0.35 0.35], 'markersize', 4);
xlabel('t [h]'); ylabel('[\mum]'); legend('viable band depth (90th pct)', 'prolif rim depth (90th pct)', 'cavity radius (1st pct r)', 'location', 'northwest'); title('internal structure'); grid on; box on;
subplot(2, 2, 4); plot(T, cprol, '-o', 'color', oi(1,:), 'markersize', 4); hold on; plot([0 1200], p.abm.c_hyp * [1 1], '--', 'color', oi(2,:));
xlabel('t [h]'); ylabel('c [-]'); legend('mean O_2 at proliferating cells', 'c_{hyp}'); title('rim oxygenation'); grid on; box on;
print(f, [S '/figs/8_snapshot_timeline.png'], '-dpng', '-r150'); close(f);

f = figure('visible', 'off', 'position', [0 0 1500 560]); stc = [0 158 115; 230 159 0; 90 90 90] / 255;
pick = [find(T == 240), find(T == 528), find(T == 816), find(T == 1200)];
for j = 1:4
  subplot(1, 4, j); c = snaps(pick(j)).cells; hold on;
  for st = 3:-1:1, m = c.state == st; scatter(c.pos(m,1), c.pos(m,2), 2, stc(st,:), 'filled'); end
  axis equal; axis([2 4 2 4]); box on; title(sprintf('t = %d h', T(pick(j)))); xlabel('x [mm]'); if j == 1, ylabel('y [mm]'); end
end
print(f, [S '/figs/9_shape_evolution.png'], '-dpng', '-r150'); close(f);
disp('ANALYSIS DONE');
