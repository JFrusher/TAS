addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
S = getenv('S'); load([S '/runD_end.mat']); p = default_params(); state = s; rng(1, 'twister');
born = zeros(96, 1); lostA = born; netA = born;
for k = 1:96   % same calls as src/engine/step_simulation.m, with area counters
  grid = project_cells_to_grid(state.cells, p);
  vmap = compute_vessel_source_map(state.vessels, p);
  state.fields.host_bed = update_host_bed(state.fields.host_bed, grid);
  state.fields.c = step_oxygen_pde(grid, vmap, state.fields.host_bed, p);
  state.fields.v = step_vegf_pde(state.fields.v, state.fields.c, grid, vmap, p);
  A0 = sum(pi * state.cells.radius.^2);
  cells = update_cell_states(state.cells, state.fields.c, p);
  n0 = size(cells.pos, 1); cells = divide_cells(cells, p);
  born(k) = (size(cells.pos, 1) - n0) * pi * p.abm.r_cell^2;
  [cells, lost] = lyse_necrotic_cells(cells, p); lostA(k) = sum(lost.area);
  cells.pos = apply_lysis_drift(cells.pos, lost);
  [cells.pos, cells.sigma] = compute_solid_stress(cells.pos, cells.radius, p);
  state.cells = cells; state.t = state.t + p.time.dt_bio;
  netA(k) = sum(pi * cells.radius.^2) - A0;
end
printf('48 h budget [mm^2/h]: born %.5f, lysed %.5f, net %.5f (check born-lysed %.5f)\n', ...
  sum(born)/48, sum(lostA)/48, sum(netA)/48, (sum(born)-sum(lostA))/48);
printf('balance ratio lysed/born = %.3f\n', sum(lostA)/sum(born));
save([S '/budget_end.mat'], 'state', 'born', 'lostA', 'netA');
