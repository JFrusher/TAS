addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
S = getenv('S'); load([S '/crash_state_J.mat']); p = default_params();
ss = [snapsH, {prev}];
printf('  t     N    P    H    N3   rough  perim  nn/contact  sig_med  frac_arrest  c@cells\n');
for i = 1:numel(ss)
  s = ss{i}; c = s.cells; m = compute_shape_metrics(c, s.fields.c, p);
  [I, J] = find_neighbor_pairs(c.pos, 0.03); d = hypot(c.pos(I,1)-c.pos(J,1), c.pos(I,2)-c.pos(J,2));
  nn = accumarray([I;J], [d;d], [numel(c.state) 1], @min, NaN);
  idx = sub2ind([300 300], floor(c.pos(:,2)/0.02)+1, floor(c.pos(:,1)/0.02)+1);
  printf('%5g %5d %4d %4d %4d   %.2f   %.2f    %.2f     %5.0f     %.2f      %.3f\n', s.t, numel(c.state), nnz(c.state==1), nnz(c.state==2), nnz(c.state==3), ...
    m.roughness, m.perimeter_factor, median(nn)/0.02, median(c.sigma), mean(c.sigma >= p.abm.sigma_arrest), mean(s.fields.c(idx)));
end
