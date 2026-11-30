addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
S = getenv('S'); load([S '/snaps.mat']); p = default_params(); rng(5, 'twister');
st.cells = snaps(end).cells; st.fields.host_bed = snaps(end).host_bed; st.fields.v = zeros(p.domain.Ny, p.domain.Nx);
st.vessels = init_host_vessels(p);
cavr = @(pos, ctr) prctile(hypot(pos(:,1) - ctr(1), pos(:,2) - ctr(2)), 1);
acc = zeros(1, 5);   % [states+division, lysis(removal), drift, mechanics, centroid shift]
cav_start = cavr(st.cells.pos, mean(st.cells.pos, 1));
for k = 1:96
  grid = project_cells_to_grid(st.cells, p); vmap = compute_vessel_source_map(st.vessels, p);
  st.fields.host_bed = update_host_bed(st.fields.host_bed, grid);
  c = step_oxygen_pde(grid, vmap, st.fields.host_bed, p);
  ctr = mean(st.cells.pos, 1); c0 = cavr(st.cells.pos, ctr);
  cells = divide_cells(update_cell_states(st.cells, c, p), p);       c1 = cavr(cells.pos, ctr);
  [cells, lost] = lyse_necrotic_cells(cells, p);                       c2 = cavr(cells.pos, ctr);
  cells.pos = apply_lysis_drift(cells.pos, lost);                      c3 = cavr(cells.pos, ctr);
  [cells.pos, cells.sigma] = compute_solid_stress(cells.pos, cells.radius, p); c4 = cavr(cells.pos, ctr);
  c5 = cavr(cells.pos, mean(cells.pos, 1));
  acc = acc + [c1 - c0, c2 - c1, c3 - c2, c4 - c3, c5 - c4];
  st.cells = cells;
end
printf('cavity radius change over 48 h [um]: total %.2f (start %.1f)\n', 1e3*(cavr(st.cells.pos, mean(st.cells.pos,1)) - cav_start), 1e3*cav_start);
names = {'phenotype+division', 'lysis (removal)', 'inward drift', 'mechanics', 'centroid shift'};
for i = 1:5, printf('  %-20s %+7.2f um\n', names{i}, 1e3*acc(i)); end
