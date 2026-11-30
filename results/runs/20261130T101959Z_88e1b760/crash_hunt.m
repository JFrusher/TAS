addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
S = getenv('S'); p = default_params(); state = init_simulation_state(p);
for k = 1:round(p.time.t_end / p.time.dt_bio)
  prev = state;
  try
    state = step_simulation(state, p);
  catch e
    printf('crash at step %d (t = %.1f h): %s\n', k, prev.t, e.message);
    save('-v7', [S '/crash_state.mat'], 'prev'); break;
  end
end
