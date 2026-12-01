addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
S = getenv('S'); load([S '/crash_state_H.mat']); p = default_params(); dom = p.domain;
% 1) crash: where are the sinks outside the mask?
rng(1, 'twister'); st = prev; grid = project_cells_to_grid(st.cells, p);
st.fields.host_bed = update_host_bed(st.fields.host_bed, grid);
c = step_oxygen_pde(grid, compute_vessel_source_map(st.vessels, p), st.fields.host_bed, p);
cells = divide_cells(update_cell_states(st.cells, c, p), p);
[cells, lost] = lyse_necrotic_cells(cells, p);
phi = project_cells_to_grid(cells, p).phi_total; [closed, enclosed] = compute_tumor_masks(phi);
idx = sub2ind([dom.Ny dom.Nx], floor(lost.pos(:,2)/dom.dy) + 1, floor(lost.pos(:,1)/dom.dx) + 1);
out = ~enclosed(idx);
printf('lysis sinks: %d, outside mask: %d (area %.2e of %.2e mm^2)\n', numel(idx), nnz(out), sum(lost.area(out)), sum(lost.area));
nb = conv2(double(~enclosed), ones(3), 'same'); 
printf('outside sinks touching the exterior (3x3): %d of %d\n', nnz(nb(idx(out)) > 0), nnz(out));
% where in the tumor: distance to the outer edge
ctr = mean(cells.pos, 1); rl = hypot(lost.pos(out,1)-ctr(1), lost.pos(out,2)-ctr(2)); rc = hypot(cells.pos(:,1)-ctr(1), cells.pos(:,2)-ctr(2));
printf('outside-sink radius %s mm vs cell r max %.3f, necrotic r range %.3f-%.3f\n', mat2str(round(rl'*1e3)/1e3), max(rc), min(rc(cells.state==3)), max(rc(cells.state==3)));
% 2) shape evolution H vs G at matching times
G = load('/home/user/TAS/results/runs/20261130T104228Z_88e1b760/snapshots.mat'); gs = G.results.snapshots;
printf('  t    H: D_enc  rough  cav   nec_reach_edge | G: rough  cav\n');
for i = 1:numel(snapsH)
  s = snapsH{i}; mH = compute_metrics_local(s.cells, s.fields.c, p); k = find([gs.t] == s.t); mG = compute_metrics_local(gs(k).cells, gs(k).c, p);
  gm = compute_growth_metrics(s, p);
  printf('%5.0f  %6.3f  %5.2f  %4.0f   %5.0f  | %5.2f  %4.0f\n', s.t, 2*gm.R_eff, mH(1), 1e3*mH(2), 1e3*mH(3), mG(1), 1e3*mG(2));
end
function m = compute_metrics_local(cells, c, p)
  ctr = mean(cells.pos, 1); d = cells.pos - ctr; r = hypot(d(:,1), d(:,2));
  bin = min(floor((atan2(d(:,2), d(:,1)) + pi)/(2*pi)*72) + 1, 72); Re = accumarray(bin, r, [72 1], @(x) prctile(x, 95));
  rn = r(cells.state == 3); bn = bin(cells.state == 3); gap = Re(bn) - rn;       % necrotic cell distance to local edge
  m = [std(Re)/mean(Re), prctile(r, 1), min(gap)];
end
