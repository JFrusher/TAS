addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
v = getenv('VARIANT'); if strcmp(v, 'accumulate'), addpath([getenv('S') '/variant']); end
printf('variant %s uses %s\n', v, which('update_cell_states'));
load([getenv('S') '/runD_end.mat']); p = default_params(); state = s;
T = []; D = []; N = []; H = []; P = [];
for k = 1:400
  state = step_simulation(state, p);
  if mod(k, 24) == 0
    m = compute_growth_metrics(state, p);
    T(end+1) = m.t; D(end+1) = 2*m.R_eff; N(end+1) = m.N_nec; H(end+1) = m.N_hyp; P(end+1) = m.N_prolif;
    printf('t=%5.0f D=%.3f P=%4d H=%4d N=%4d\n', m.t, D(end), P(end), H(end), N(end)); fflush(stdout);
  end
end
late = T >= T(end) - 100; q = polyfit(T(late), D(late)/2, 1);
printf('RESULT %s: late dR/dt = %.3f um/h, D_end %.3f\n', v, 1e3*q(1), D(end));
