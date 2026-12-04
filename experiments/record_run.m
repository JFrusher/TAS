function meta = record_run(root, g0, params, run, results, data_name)
%% ========================================================================
% FILE:         experiments/record_run.m
% ROLE:         Write the complete record of one finished or crashed run (git check, manifest, data, DVC, log, report, index, report pack, browser).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — provenance orchestration (docs/RUN_RECORDS.md)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/{code_changed_since, acquire_dir_lock, write_run_manifest, track_with_dvc, append_run_log}.m,
%                        analysis/{write_run_report, build_notebook_index, build_report_pack, build_records_browser}.m
%   - Downstream Callers:experiments/run_snapshot_series.m (both the completed and the crashed path; also via run_phase_sweep workers)
%   - Coupled Modules:   results/run_log.csv, docs/NOTEBOOK.md
%   - Verification Test: tests/unit/test_run_snapshot_series.m
%
% INPUTS:       root — repo whose results/ and docs/ receive the record; g0 — git provenance taken
%               when the run started; params; run (hypothesis, runtime_sec, metrics incl. status);
%               results — struct saved as the data file; data_name — e.g. 'snapshots.mat'
% OUTPUTS:      meta — the written manifest
% ASSUMPTIONS:  The same rule for every run: refuse to record (error, nothing written) if the
%               simulation code (src, config, experiments) differs from g0.commit, so no record
%               names the wrong code. Records, docs, analysis and tests may change meanwhile.
%               Writing holds results/.record.lock, so runs finishing at once (run_phase_sweep) do not
%               interleave run_log rows, DVC or the index rebuilds.
% ========================================================================
if code_changed_since(root, g0.commit, {'src', 'config', 'experiments'})
    error('record_run:moved', 'Simulation code (src, config, experiments) changed since the run started at %s; record refused.', g0.short_commit);
end
release = acquire_dir_lock(fullfile(root, 'results', '.record.lock'), 1800); %#ok<NASGU> % parallel runs record one at a time
run.outputs = {data_name};
meta = write_run_manifest(fullfile(root, 'results', 'runs'), g0, params, run);
save(meta.outputs{1}, 'results', 'params', 'meta', '-v7');
track_with_dvc(meta.outputs{1});
append_run_log(fullfile(root, 'results', 'run_log.csv'), meta);
write_run_report(meta.out_dir, params);
build_notebook_index(root);
build_report_pack(root);
build_records_browser(root);
end
