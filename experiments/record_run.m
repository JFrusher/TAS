function meta = record_run(root, g0, params, run, results, data_name)
%% ========================================================================
% FILE:         experiments/record_run.m
% ROLE:         Write the complete record of one finished or crashed run (git check, manifest, data, DVC, log, report, index, report pack).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — provenance orchestration (docs/RUN_RECORDS.md)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/{get_git_provenance, write_run_manifest, track_with_dvc, append_run_log}.m,
%                        analysis/{write_run_report, build_notebook_index, build_report_pack}.m
%   - Downstream Callers:experiments/run_snapshot_series.m (both the completed and the crashed path)
%   - Coupled Modules:   results/run_log.csv, docs/NOTEBOOK.md
%   - Verification Test: tests/unit/test_run_snapshot_series.m
%
% INPUTS:       root — repo whose results/ and docs/ receive the record; g0 — git provenance taken
%               when the run started; params; run (hypothesis, runtime_sec, metrics incl. status);
%               results — struct saved as the data file; data_name — e.g. 'snapshots.mat'
% OUTPUTS:      meta — the written manifest
% ASSUMPTIONS:  The same rule for every run: refuse to record (error, nothing written) if HEAD
%               moved or the tree got dirty since g0, so no record names the wrong commit.
% ========================================================================
g1 = get_git_provenance(root);
if ~strcmp(g1.commit, g0.commit) || g1.dirty
    error('record_run:moved', 'Git HEAD changed or tree got dirty during the run (%s -> %s); record refused.', g0.short_commit, g1.short_commit);
end
run.outputs = {data_name};
meta = write_run_manifest(fullfile(root, 'results', 'runs'), root, params, run);
save(meta.outputs{1}, 'results', 'params', 'meta', '-v7');
track_with_dvc(meta.outputs{1});
append_run_log(fullfile(root, 'results', 'run_log.csv'), meta);
write_run_report(meta.out_dir, params);
build_notebook_index(root);
build_report_pack(root);
end
