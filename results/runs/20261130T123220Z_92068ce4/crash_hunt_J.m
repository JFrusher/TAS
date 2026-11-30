addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
S = getenv('S'); p = default_params(); state = init_simulation_state(p); snapsH = {};
for k = 1:round(p.time.t_end / p.time.dt_bio)
  prev = state;
  try
    state = step_simulation(state, p);
    if mod(k, 96) == 0, snapsH{end+1} = state; end
  catch e
    printf('crash at step %d (t = %.1f h): %s\n', k, prev.t, e.message);
    save('-v7', [S '/crash_state_J.mat'], 'prev', 'snapsH'); break;
  end
end
% also keep 48 h snapshots up to the crash for shape analysis
