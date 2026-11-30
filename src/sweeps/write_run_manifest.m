function manifest = write_run_manifest(results_dir, git, params, run)
%% ========================================================================
% FILE:         src/sweeps/write_run_manifest.m
% ROLE:         Assemble the provenance manifest of one completed run and write it as run_manifest.json.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — provenance utility (CLAUDE.md section 5, result provenance)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   git struct (src/sweeps/get_git_provenance.m, taken at run start), src/sweeps/hash_params.m, config/default_params.m
%   - Downstream Callers:experiments/run_baseline_demo.m (top-level runners only, never the time loop)
%   - Coupled Modules:   src/sweeps/append_run_log.m (consumes the returned manifest)
%   - Verification Test: tests/unit/test_write_run_manifest.m
%
% INPUTS:       results_dir — parent folder; the run gets results_dir/<run_id>/
%               git — provenance struct (commit, short_commit, branch, dirty[, dirty_scope]) taken
%               when the run started; params — resolved parameter struct
%               run.hypothesis non-empty text (what the run tests),
%               run.outputs {1 x K} artifact file names (relative to the run folder),
%               run.runtime_sec [s], run.metrics struct of scalar summary metrics
% OUTPUTS:      manifest struct (also written to <run folder>/run_manifest.json) with
%               run_id, timestamp_utc, hypothesis, git, environment, reproducibility, outputs,
%               runtime_sec, metrics, out_dir, manifest_path
% ASSUMPTIONS:  run_id = <UTC yyyymmddTHHMMSSZ>_<first 8 hex of param hash>. The runner saves
%               its artifacts into manifest.out_dir after this call, under the listed names.
% ========================================================================
if ~isfield(run, 'hypothesis') || ~ischar(run.hypothesis) || isempty(strtrim(run.hypothesis))
    error('write_run_manifest:hypothesis', 'run.hypothesis must be non-empty text.');
end
stamp = char(javaMethod('now', 'java.time.Instant').toString());   % ISO-8601 UTC
stamp = [regexprep(stamp, '\.\d+Z$', ''), 'Z'];
phash = hash_params(params);

manifest.run_id = [regexprep(stamp, '[-:]', ''), '_', phash(1:8)];
manifest.timestamp_utc = stamp;
manifest.hypothesis = run.hypothesis;
manifest.git = git;                                % provenance captured by the caller when the run started
manifest.environment = struct('matlab_version', version, 'arch', computer('arch'));
manifest.reproducibility = struct('rng_seed', double(params.seed), 'rng_generator', 'twister', ...
    'param_hash_sha256', phash, 'params', params);
manifest.out_dir = fullfile(results_dir, manifest.run_id);
manifest.outputs = cellfun(@(f) fullfile(manifest.out_dir, f), run.outputs, 'UniformOutput', false);
manifest.runtime_sec = run.runtime_sec;
manifest.metrics = run.metrics;
manifest.manifest_path = fullfile(manifest.out_dir, 'run_manifest.json');

mkdir(manifest.out_dir);
fid = fopen(manifest.manifest_path, 'w');
fprintf(fid, '%s\n', jsonencode(manifest));
fclose(fid);
end
