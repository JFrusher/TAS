%% ========================================================================
% FILE:         tests/unit/test_run_records_pipeline.m
% ROLE:         End-to-end check of the record chain on a throwaway repo: manifest, log, report, figures, index.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — record-keeping test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/*, analysis/{write_run_report, build_notebook_index, plot_*}.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   tests/unit/test_run_records_integrity.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'analysis'), fullfile(root, 'tests', 'helpers'));

%% Short real run -> standard data -> report with 4 figures -> index marks it complete
p = small_test_params(); p.abm.R0 = 0.25;                 % ~570 cells: every 5-degree sector occupied
tmp = tempname(); mkdir(fullfile(tmp, 'results', 'runs')); mkdir(fullfile(tmp, 'docs'));
st = init_simulation_state(p); hist = compute_growth_metrics(st, p);
snaps = struct('t', {}, 'cells', {}, 'c', {}, 'v', {}, 'host_bed', {}, 'vessels', {});
for k = 1:3
    st = step_simulation(st, p); hist(end + 1, 1) = compute_growth_metrics(st, p);
    snaps(end + 1) = struct('t', st.t, 'cells', st.cells, 'c', st.fields.c, 'v', st.fields.v, 'host_bed', st.fields.host_bed, 'vessels', st.vessels);
end
run = struct('outputs', {{'snapshots.mat'}}, 'runtime_sec', 1, 'hypothesis', 'pipeline smoke test', ...
             'metrics', struct('D_end_mm', 2 * hist(end).R_eff));
man = write_run_manifest(fullfile(tmp, 'results', 'runs'), get_git_provenance(tmp), p, run);
results = struct('history', hist, 'snapshots', snaps, 'final_state', st);
save(man.outputs{1}, 'results', '-v7');
append_run_log(fullfile(tmp, 'results', 'run_log.csv'), man);
fid = fopen(fullfile(tmp, 'docs', 'EXPERIMENT_LOG.md'), 'w');
fprintf(fid, '# Log\n\n## Entries\n\n### smoke\n- **run_id:** `%s`\n- **Author:** test\n- **Takeaway:** ok.\n', man.run_id); fclose(fid);

rep = write_run_report(man.out_dir, p);
txt = fileread(rep);
figs = {'growth_curves', 'spatial_snapshots', 'radial_profiles', 'shape_metrics'};
for k = 1:numel(figs)
    assert(exist(fullfile(man.out_dir, 'figures', [figs{k} '.png']), 'file') == 2, figs{k});
    assert(~isempty(strfind(txt, ['figures/' figs{k} '.png'])), figs{k});
end
assert(~isempty(strfind(txt, 'pipeline smoke test')) && ~isempty(strfind(txt, man.run_id)));
assert(~isempty(strfind(txt, '| `snapshots.mat` | yes | no |')));     % present, not DVC-tracked here
idx = fileread(build_notebook_index(tmp));
assert(~isempty(strfind(idx, man.run_id)) && ~isempty(strfind(idx, 'complete')) && isempty(strfind(idx, 'MISSING')));

%% Legacy run without standard data: report still written, says no figures
rmdir(fullfile(man.out_dir, 'figures'), 's'); delete(man.outputs{1});
txt = fileread(write_run_report(man.out_dir, p));
assert(~isempty(strfind(txt, 'No figures')) && ~isempty(strfind(txt, '| `snapshots.mat` | no | no |')));

%% Index flags a run whose log entry is incomplete
fid = fopen(fullfile(tmp, 'docs', 'EXPERIMENT_LOG.md'), 'w');
fprintf(fid, '# Log\n\n## Entries\n\n### smoke\n- **run_id:** `%s`\n- **Author:** test\n- **Takeaway:** pending\n', man.run_id); fclose(fid);
assert(~isempty(strfind(fileread(build_notebook_index(tmp)), 'MISSING')));
rmdir(tmp, 's');
