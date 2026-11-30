addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
S = getenv('S'); load([S '/snaps.mat']); p = default_params(); rng(5, 'twister');
sn = snaps(end); cells = update_cell_states(sn.cells, sn.c, p); cells = divide_cells(cells, p);
[cells, lost] = lyse_necrotic_cells(cells, p);
ctr = mean(cells.pos, 1); r0 = hypot(cells.pos(:,1) - ctr(1), cells.pos(:,2) - ctr(2));
p1 = apply_lysis_drift(cells.pos, lost);           r1 = hypot(p1(:,1) - ctr(1), p1(:,2) - ctr(2));
[p2, ~] = compute_solid_stress(p1, cells.radius, p); r2 = hypot(p2(:,1) - ctr(1), p2(:,2) - ctr(2));
q = prctile(r0, [5 25 50 75 95]);
printf('lost area this step %.5f mm^2 from %d necrotic cells\n', sum(lost.area), numel(lost.area));
printf('radial displacement per step [um] (negative = inward)\n  band        drift   mechanics   net\n');
edges = [0 q 10]; names = {'<5%(cav edge)', '5-25%', '25-50%', '50-75%', '75-95%', '>95%(rim)'};
for b = 1:6
  m = r0 >= edges(b) & r0 < edges(b+1);
  printf('  %-14s %7.3f  %7.3f  %7.3f\n', names{b}, 1e3*mean(r1(m) - r0(m)), 1e3*mean(r2(m) - r1(m)), 1e3*mean(r2(m) - r0(m)));
end
printf('cavity (1st pct r): before %.1f, after drift %.1f, after mechanics %.1f um\n', 1e3*prctile(r0,1), 1e3*prctile(r1,1), 1e3*prctile(r2,1));
% where is the lost area? radius of lost cells vs cavity edge
rl = hypot(lost.pos(:,1) - ctr(1), lost.pos(:,2) - ctr(2));
printf('lost-area radius: 5th %.0f, median %.0f, 95th %.0f um\n', 1e3*prctile(rl,5), 1e3*median(rl), 1e3*prctile(rl,95));
% compression drift creates: overlap after drift vs before
[I, J] = find_neighbor_pairs(cells.pos, 2.2 * p.abm.r_cell); g0 = hypot(cells.pos(I,1)-cells.pos(J,1), cells.pos(I,2)-cells.pos(J,2)) - cells.radius(I) - cells.radius(J);
[I, J] = find_neighbor_pairs(p1, 2.2 * p.abm.r_cell); g1 = hypot(p1(I,1)-p1(J,1), p1(I,2)-p1(J,2)) - cells.radius(I) - cells.radius(J);
printf('total pair overlap [um]: before drift %.1f, after drift %.1f\n', 1e3*sum(max(-g0,0)), 1e3*sum(max(-g1,0)));
