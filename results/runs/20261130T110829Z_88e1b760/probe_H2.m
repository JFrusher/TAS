1;
function m = compute_metrics_local(cells, c, p)
  ctr = mean(cells.pos, 1); d = cells.pos - ctr; r = hypot(d(:,1), d(:,2));
  bin = min(floor((atan2(d(:,2), d(:,1)) + pi)/(2*pi)*72) + 1, 72); Re = accumarray(bin, r, [72 1], @(x) prctile(x, 95));
  rn = r(cells.state == 3); bn = bin(cells.state == 3); gap = Re(bn) - rn;       % necrotic cell distance to local edge
  m = [std(Re)/mean(Re), prctile(r, 1), min(gap)];
end
addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
S = getenv('S'); load([S '/crash_state_H.mat']); p = default_params();
% 2) shape evolution H vs G at matching times
G = load('/home/user/TAS/results/runs/20261130T104228Z_88e1b760/snapshots.mat'); gs = G.results.snapshots;
printf('  t    H: D_enc  rough  cav   nec_reach_edge | G: rough  cav\n');
for i = 1:numel(snapsH)
  s = snapsH{i}; mH = compute_metrics_local(s.cells, s.fields.c, p); k = find([gs.t] == s.t); mG = compute_metrics_local(gs(k).cells, gs(k).c, p);
  gm = compute_growth_metrics(s, p);
  printf('%5.0f  %6.3f  %5.2f  %4.0f   %5.0f  | %5.2f  %4.0f\n', s.t, 2*gm.R_eff, mH(1), 1e3*mH(2), 1e3*mH(3), mG(1), 1e3*mG(2));
end
