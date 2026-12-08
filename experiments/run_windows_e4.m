% FILE:   experiments/run_windows_e4.m
% ROLE:   Run E4, the convergence check (runs 145-165), on the Windows PC.
% Hypothesis: docs/EXPERIMENT_LOG.md, entry of 2026-12-05 (E4), approved 2026-12-07. Re-entrant: run it again after a
% restart. See docs/RUN_ON_WINDOWS.md. Citations: none (orchestration).
n_workers = 3;   % physical cores minus one; edit before starting
root = fileparts(fileparts(mfilename('fullpath')));
cd(root); addpath(fullfile(root, 'experiments'), fullfile(root, 'config'));
h = ['Convergence on the final model (EXPERIMENT_LOG 2026-12-05, E4, runs 145-165): E4-1 at each factor (dx, dt_bio, ' ...
     'n_mech_iter) the default''s seed-mean band-free plateau D lies within 2 % of the finest level''s; E4-2 the default''s ' ...
     'seed-mean fingering onset lies within 48 h of the finest level''s; E4-3 at dx 10 um (vascular) the regime label at ' ...
     't_ref 408 h matches the seed-matched baseline on >= 2 of 3 seeds and the restart lies within 48 h of it'];
job = @(n, p) struct('name', sprintf('r%d', n), 'params', p);
J = struct('name', {}, 'params', {}); n = 145;
for row = 1:7                  % 145-150 dx 10, 40; 151-156 dt 0.25, 1.0; 157-162 iter 5, 20; 163-165 dx 10 vascular
    for s = 1:3
        p = default_params(); p.seed = uint32(s); p.pde.k_reg = Inf;
        switch row
            case {1, 2, 7}
                dx = [0.01 0.04 0 0 0 0 0.01]; dx = dx(row);
                p.domain.dx = dx; p.domain.dy = dx;
                p.domain.Nx = round(p.domain.Lx / dx); p.domain.Ny = round(p.domain.Ly / dx);
                if row == 7, p.pde.k_reg = 1 / 168; p.vasc.p_sprout = 0.02; end   % baseline 52-54 arm
            case {3, 4}, p.time.dt_bio = 0.25 * 4 ^ (row - 3); p.time.dt_pde = p.time.dt_bio;
            case {5, 6}, p.abm.n_mech_iter = 5 * 4 ^ (row - 5);
        end
        J(end + 1) = job(n, p); n = n + 1; %#ok<SAGROW>
    end
end
out = run_phase_sweep('e4_convergence', h, J, n_workers);
for k = 1:numel(out), fprintf('e4 %s %s %s\n', out(k).name, out(k).status, out(k).run_id); end
fprintf('NEXT: E4 runs 145-165 finished; analyse them and fill the EXPERIMENT_LOG evidence.\n');
