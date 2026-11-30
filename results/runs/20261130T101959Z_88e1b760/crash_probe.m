addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
S = getenv('S'); load([S '/crash_state.mat']); p = default_params(); rng(1, 'twister');
st = prev; grid = project_cells_to_grid(st.cells, p);
st.fields.host_bed = update_host_bed(st.fields.host_bed, grid);
c = step_oxygen_pde(grid, compute_vessel_source_map(st.vessels, p), st.fields.host_bed, p);
cells = divide_cells(update_cell_states(st.cells, c, p), p);
[cells, lost] = lyse_necrotic_cells(cells, p);
phi = project_cells_to_grid(cells, p).phi_total;
[closed, enclosed] = compute_tumor_masks(phi); void = enclosed & ~closed;
ctr = mean(cells.pos, 1); r = hypot(cells.pos(:,1) - ctr(1), cells.pos(:,2) - ctr(2));
[iy, ix] = find(void); vp = ([ix iy] - 0.5) * p.domain.dx; rv = hypot(vp(:,1) - ctr(1), vp(:,2) - ctr(2));
printf('cells %d, lysis lost %.5f mm^2, void %d grid cells = %.4f mm^2\n', numel(r), sum(lost.area), nnz(void), nnz(void) * p.domain.dx^2);
printf('void radius from centroid: min %.0f, median %.0f, max %.0f um; cell r min %.0f um\n', 1e3*min(rv), 1e3*median(rv), 1e3*max(rv), 1e3*min(r));
q = apply_lysis_drift(cells.pos, lost, phi, p);
r1 = hypot(q(:,1) - ctr(1), q(:,2) - ctr(2));
z = r1 == 0;
printf('cells mapped to the centroid: %d (their pre-drift r: %s um)\n', nnz(z), mat2str(round(1e3*r(z))'));
[u, ~, j] = unique(q, 'rows'); printf('duplicate positions after drift: %d\n', numel(r) - size(u, 1));
% which cells: inside the void region?
gi = sub2ind(size(phi), floor(cells.pos(:,2)/p.domain.dy) + 1, floor(cells.pos(:,1)/p.domain.dx) + 1);
printf('cells sitting in enclosed grid cells that are not "closed": %d; states of centroid-mapped cells: %s\n', nnz(~closed(gi)), mat2str(double(cells.state(z))'));
% area inside r for the centroid-mapped cells: void inside vs disk area
for i = find(z)'
  printf('  cell r=%.0f um: void area inside %.5f, disk %.5f mm^2\n', 1e3*r(i), nnz(void(:) & 0) + sum(rv < r(i)) * p.domain.dx^2, pi * r(i)^2);
end
