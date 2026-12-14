% FILE:   experiments/run_sink_fix_check.m
% ROLE:   Run the two checks of the freed-space lysis sink: A1 seed 1 (run 226) and the vascular baseline seed 1 (run 227).
% Hypotheses: docs/EXPERIMENT_LOG.md, entry of 2026-12-14 (lysis sink pile-up). Researcher chose "fix, then measure the
% shift" on 2026-12-14. Re-entrant: run it again after a restart; finished runs return at once, unfinished ones resume
% from checkpoints. Citations: none (orchestration).
n_workers = 2;
root = fileparts(fileparts(mfilename('fullpath')));
cd(root); addpath(fullfile(root, 'experiments'), fullfile(root, 'config'));
h = ['Freed-space lysis sink (EXPERIMENT_LOG 2026-12-14, runs 226-227): S1 run 226 (k_apo = 0, p_sprout 0.02, seed 1, ' ...
     'as run 60) reaches 1200 h, its peak 22 um-bin packing stays below 12 (runs 66-80 peak 11.1; old code 34 at 768 h); ' ...
     'S2 run 227 (vascular baseline, seed 1, as run 52) ends within 5 % of run 52''s D_end 4.82 mm, so recorded results stand'];
job = @(n, p) struct('name', sprintf('r%d', n), 'params', p);
p = default_params(); p.seed = uint32(1); p.vasc.p_sprout = 0.02; p.abm.k_apo = 0;
jobs = job(226, p);
p = default_params(); p.seed = uint32(1); p.vasc.p_sprout = 0.02;
jobs(2) = job(227, p);
out = run_phase_sweep('sink_fix_8mm', h, jobs, n_workers);
for k = 1:numel(out), fprintf('sink_fix_8mm %s %s %s\n', out(k).name, out(k).status, out(k).run_id); end
fprintf('NEXT: runs 226-227 finished; dvc push, then commit and push results and docs.\n');
