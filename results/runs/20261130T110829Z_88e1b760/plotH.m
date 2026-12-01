S = getenv('S'); load([S '/crash_state_H.mat']); graphics_toolkit('qt'); addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config'); p = default_params();
stc = [0 158 115; 230 159 0; 90 90 90] / 255; ss = [snapsH, {prev}]; pick = [3 6 8 numel(ss)];
f = figure('visible', 'off', 'position', [0 0 1600 430]);
for j = 1:4
  subplot(1, 4, j); hold on; s = ss{pick(j)}; c = s.cells;
  [cl, en] = compute_tumor_masks(project_cells_to_grid(c, p).phi_total); x = ((1:300) - 0.5) * 0.02;
  imagesc(x, x, double(en) * 0.15 + double(cl) * 0.1); colormap(gca, flipud(gray));
  for st = 3:-1:1, m = c.state == st; scatter(c.pos(m,1), c.pos(m,2), 2, stc(st,:), 'filled'); end
  axis xy equal; axis([2.1 3.9 2.1 3.9]); box on; title(sprintf('run H  t = %g h', s.t)); xlabel('x [mm]');
end
print(f, [S '/figs_runG/11_runH_crash_shapes.png'], '-dpng', '-r150'); close(f); disp ok
