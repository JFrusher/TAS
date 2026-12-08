% FILE:   experiments/run_windows_kreg_vascular.m
% ROLE:   Run the approved k_reg sweep (runs 81-86) and the vascular ablations (60-62, 66-68, 72-80) on the Windows PC.
% Hypotheses: docs/EXPERIMENT_LOG.md, entries of 2026-12-02/03 (approved); moved from the cloud by the researcher on
% 2026-12-07. Same sweep names, job names and params as the cloud driver, so a sweep resumes wherever it was started.
% Re-entrant: run it again after a restart; finished runs return at once, unfinished ones resume from checkpoints.
% See docs/RUN_ON_WINDOWS.md. Citations: none (orchestration).
n_workers = 3;   % physical cores minus one; edit before starting
root = fileparts(fileparts(mfilename('fullpath')));
cd(root); addpath(fullfile(root, 'experiments'), fullfile(root, 'config'));
hA = ['Ablations of the five new mechanisms at 8 mm (EXPERIMENT_LOG 2026-12-02, revised 2026-12-03, runs 57-80): ' ...
      'A3 k_reg = Inf avascular (69-71) has a dormant window on >= 2 of 3 seeds and a core onset earlier than baseline (396-420 h);' ...
      'A1 k_apo = 0 (57-59) and A2 K_cyc = 0 (63-65), both with k_reg = Inf, have a larger plateau D than 69-71; ' ...
      'A4 k_reg = Inf vascular (72-74) has its first perfused sprout node inside the tumour earlier than baseline; ' ...
      'A5 unweighted O2 supply (75-77) has more live cells at 600 h than baseline; A6 VEGF uptake by perfused nodes only ' ...
      '(78-80) has an earlier first perfused sprout inside and more sprout nodes at 600 h than baseline'];
hC = ['Core onset against the regression rate (EXPERIMENT_LOG 2026-12-03, runs 81-86): C1 first N_anoxic > 50 within ' ...
      '80-137 h at k_reg = 1/48 h (81-83) and 633-887 h at k_reg = 1/336 h (84-86); C2 no dormant window in 84-86'];
job = @(n, p) struct('name', sprintf('r%d', n), 'params', p);

kr = struct('name', {}, 'params', {});
for k = 1:6
    p = default_params(); p.seed = uint32(mod(k - 1, 3) + 1); p.pde.k_reg = 1 / 48;
    if k > 3, p.pde.k_reg = 1 / 336; end
    kr(end + 1) = job(80 + k, p); %#ok<SAGROW>
end
va = struct('name', {}, 'params', {});
for g = [72 60 66 75 78]
    for s = 1:3
        p = default_params(); p.seed = uint32(s); p.vasc.p_sprout = 0.02;
        switch g
            case 72, p.pde.k_reg = Inf;
            case 60, p.abm.k_apo = 0;
            case 66, p.abm.K_cyc = 0;
            case 75, p.vasc.o2_map = 'perfused_unweighted';
            case 78, p.vasc.vegf_map = 'perfused_unweighted';
        end
        va(end + 1) = job(g + s - 1, p); %#ok<SAGROW>
    end
end

sweeps = {'kreg_8mm', hC, kr; 'ablations_8mm_vascular', hA, va};
for i = 1:size(sweeps, 1)
    out = run_phase_sweep(sweeps{i, 1}, sweeps{i, 2}, sweeps{i, 3}, n_workers);
    for k = 1:numel(out), fprintf('%s %s %s %s\n', sweeps{i, 1}, out(k).name, out(k).status, out(k).run_id); end
end
fprintf('NEXT: runs 60-62, 66-68, 72-86 finished; dvc push, then commit and push results and docs.\n');
