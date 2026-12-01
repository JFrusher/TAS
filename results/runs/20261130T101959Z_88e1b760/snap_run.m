addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
S = getenv('S'); p = default_params();
state = init_simulation_state(p);
snaps = struct('t', {}, 'cells', {}, 'c', {}, 'host_bed', {}); hist = compute_growth_metrics(state, p);
for k = 1:round(p.time.t_end / p.time.dt_bio)
  state = step_simulation(state, p);
  if mod(k, 24) == 0, hist(end + 1) = compute_growth_metrics(state, p); end
  if mod(k, 96) == 0
    snaps(end + 1) = struct('t', state.t, 'cells', state.cells, 'c', state.fields.c, 'host_bed', state.fields.host_bed);
    printf('t=%5.0f D=%.3f\n', state.t, 2 * hist(end).R_eff); fflush(stdout);
  end
end
save('-v7', [S '/snaps.mat'], 'snaps', 'hist');
disp('SNAPS DONE');
