function append_run_log(log_path, manifest)
%% ========================================================================
% FILE:         src/sweeps/append_run_log.m
% ROLE:         Append one summary row for a completed run to the CSV run logbook.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — provenance utility (RFC 4180 CSV quoting)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/write_run_manifest.m (manifest)
%   - Downstream Callers:experiments/run_baseline_demo.m (top-level runners only)
%   - Coupled Modules:   results/run_log.csv
%   - Verification Test: tests/unit/test_append_run_log.m
%
% INPUTS:       log_path — CSV file (created with a header if absent); manifest struct
% OUTPUTS:      none (one line appended)
% ASSUMPTIONS:  Append-only: existing rows are never rewritten. Every field is quoted and
%               inner quotes doubled, so JSON with commas/quotes stays one field.
% ========================================================================
cols = {'run_id', 'timestamp_utc', 'git_commit', 'git_dirty', 'param_hash', 'seed', ...
        'runtime_sec', 'summary_metrics_json', 'manifest_path'};
vals = {manifest.run_id, manifest.timestamp_utc, manifest.git.commit, ...
        mat2str(manifest.git.dirty), manifest.reproducibility.param_hash_sha256, ...
        sprintf('%d', manifest.reproducibility.rng_seed), sprintf('%.3f', manifest.runtime_sec), ...
        jsonencode(manifest.metrics), manifest.manifest_path};

is_new = ~exist(log_path, 'file');
fid = fopen(log_path, 'a');
if is_new
    fprintf(fid, '%s\n', strjoin(cols, ','));
end
fprintf(fid, '%s\n', strjoin(cellfun(@(v) ['"', strrep(v, '"', '""'), '"'], vals, 'UniformOutput', false), ','));
fclose(fid);
end
