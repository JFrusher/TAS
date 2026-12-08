% FILE:   experiments/run_windows_e5_e9.m
% ROLE:   Run the approved sweeps E5 (runs 90-116), E5b (117-119), E6/E7 (120-136), E9 (137-142) and E8a (143-144)
%         on the Windows PC, one sweep after another.
% Hypotheses: docs/EXPERIMENT_LOG.md, entries of 2026-12-05, approved 2026-12-07. Run after E4 has passed
% (run_windows_e4.m); every job reads default_params at launch, so a default refined after E4 is picked up.
% Re-entrant: run it again after a restart. See docs/RUN_ON_WINDOWS.md. Citations: none (orchestration).
n_workers = 3;   % physical cores minus one; edit before starting
root = fileparts(fileparts(mfilename('fullpath')));
cd(root); addpath(fullfile(root, 'experiments'), fullfile(root, 'config'));
job = @(n, p) struct('name', sprintf('r%d', n), 'params', p);

hE5 = ['Plateau size predicted across O2 uptake and lysis (EXPERIMENT_LOG 2026-12-05, E5, runs 90-116): E5-1 at each of ' ...
       'the 9 points the seed-mean band-free plateau D lies within 10 % of the balance prediction; E5-2 rim width w within ' ...
       '10 %; E5-3 beta within 25 % and b within 10 % of the prediction at all 9 points'];
E5 = struct('name', {}, 'params', {}); n = 90;
for kc = [400 800 1600]
    for kl = [0.015 0.03 0.06]
        for s = 1:3
            p = default_params(); p.seed = uint32(s); p.pde.k_reg = Inf; p.vasc.x_parent = [1.5, 6.5];
            p.pde.k_uptake_c = kc; p.abm.k_lys = kl; p.abm.tau_void = 1 / kl;
            E5(end + 1) = job(n, p); n = n + 1; %#ok<SAGROW>
        end
    end
end

hE5b = ['Doubled apoptosis (EXPERIMENT_LOG 2026-12-05, E5b, runs 117-119): E5b-1 a band-free plateau (0.2 um/h, >= 200 h) ' ...
        'on at least 2 of 3 seeds; E5b-2 the seed-mean plateau D lies within 10 % of the predicted 0.839 mm'];
E5b = struct('name', {}, 'params', {});
for s = 1:3
    p = default_params(); p.seed = uint32(s); p.pde.k_reg = Inf; p.abm.k_apo = 2 * p.abm.k_apo;
    E5b(end + 1) = job(116 + s, p); %#ok<SAGROW>
end

hE6 = ['Plateau length against surface tension, with the onset prediction (EXPERIMENT_LOG 2026-12-05, E6/E7, runs 120-136): ' ...
       'E6-1 gamma lengthens the time from core onset to fingering; E6-2 at each gamma > 0 the plateau D lies within 3 % of ' ...
       'the default; E6-3 fewer than 2 of 5 gamma = 0 seeds have a band-free plateau >= 200 h; E7 onset predicted from gamma = 0'];
E6 = struct('name', {}, 'params', {}); n = 120;
for g = [0 1e-4 3e-4]
    for s = 1:5
        p = default_params(); p.seed = uint32(s); p.pde.k_reg = Inf; p.pde.gamma_tension = g;
        E6(end + 1) = job(n, p); n = n + 1; %#ok<SAGROW>
    end
end
for s = 4:5                                           % default gamma at seeds 4-5; seeds 1-3 are runs 69-71
    p = default_params(); p.seed = uint32(s); p.pde.k_reg = Inf;
    E6(end + 1) = job(n, p); n = n + 1; %#ok<SAGROW>
end

hE9 = ['Pruning threshold (EXPERIMENT_LOG 2026-12-05, E9, runs 137-142): E9-1 wss_crit 0.3 Pa keeps the baseline regime; ' ...
       'E9-2 0.1 Pa weakens the crashes; wss_crit becomes a map axis if the label differs from baseline on >= 2 of 3 seeds'];
E9 = struct('name', {}, 'params', {}); n = 137;
for w = [0.3 0.1]
    for s = 1:3
        p = default_params(); p.seed = uint32(s); p.vasc.p_sprout = 0.02; p.vasc.wss_crit = w;
        E9(end + 1) = job(n, p); n = n + 1; %#ok<SAGROW>
    end
end

hE8 = ['Cell stiffness (EXPERIMENT_LOG 2026-12-05, E8a, runs 143-144): E8a-1 no cell reaches sigma_arrest at E_cell 0.5 or ' ...
       '2 kPa, so each run matches run 69 in every history field and cell position'];
E8 = struct('name', {}, 'params', {});
for k = 1:2
    p = default_params(); p.seed = uint32(1); p.pde.k_reg = Inf; p.abm.E_cell = 500 * 4 ^ (k - 1);
    E8(end + 1) = job(142 + k, p); %#ok<SAGROW>
end

sweeps = {'e5_plateau_size', hE5, E5; 'e5b_apoptosis', hE5b, E5b; 'e6_gamma', hE6, E6; 'e9_wss', hE9, E9; 'e8a_ecell', hE8, E8};
for i = 1:size(sweeps, 1)
    out = run_phase_sweep(sweeps{i, 1}, sweeps{i, 2}, sweeps{i, 3}, n_workers);
    for k = 1:numel(out), fprintf('%s %s %s %s\n', sweeps{i, 1}, out(k).name, out(k).status, out(k).run_id); end
end
fprintf('NEXT: runs 90-144 finished; dvc push, then commit and push results and docs.\n');
