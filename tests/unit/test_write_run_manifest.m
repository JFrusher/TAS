%% ========================================================================
% FILE:         tests/unit/test_write_run_manifest.m
% ROLE:         Unit-test every branch and edge case of src/sweeps/write_run_manifest.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/write_run_manifest.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
run.outputs = {'a.mat', 'fig.png'};
run.runtime_sec = 12.5;
run.hypothesis = 'manifest test';
run.metrics = struct('plateau_diameter_mm', 1.4, 'N_nec', 3);
tmp = tempname(); mkdir(tmp);

%% Manifest fields, run folder and JSON file (non-repo folder: unknown git, dirty)
m = write_run_manifest(tmp, get_git_provenance(tmp), p, run);
assert(~isempty(regexp(m.timestamp_utc, '^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ$', 'once')));
assert(~isempty(regexp(m.run_id, '^\d{8}T\d{6}Z_[0-9a-f]{8}$', 'once')));
assert(strcmp(m.run_id(end-7:end), m.reproducibility.param_hash_sha256(1:8)));
assert(strcmp(m.git.commit, 'unknown') && m.git.dirty);
assert(strcmp(m.environment.matlab_version, version) && strcmp(m.environment.arch, computer('arch')));
assert(m.reproducibility.rng_seed == double(p.seed) && strcmp(m.reproducibility.rng_generator, 'twister'));
assert(isequal(m.outputs, {fullfile(m.out_dir, 'a.mat'), fullfile(m.out_dir, 'fig.png')}));
assert(m.runtime_sec == 12.5 && isequal(m.metrics, run.metrics) && strcmp(m.hypothesis, 'manifest test'));
assert(exist(m.manifest_path, 'file') == 2 && strcmp(m.out_dir, fullfile(tmp, m.run_id)));

%% Written JSON round-trips, including the full params struct
j = jsondecode(fileread(m.manifest_path));
assert(strcmp(j.run_id, m.run_id) && j.metrics.N_nec == 3);
assert(j.reproducibility.params.abm.k_lys == p.abm.k_lys);
assert(strcmp(j.reproducibility.param_hash_sha256, hash_params(p)));

%% Inside a clean worktree: real commit recorded, not dirty
repo = tempname(); mkdir(repo);
system(sprintf('git -C "%s" init -q && git -C "%s" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init', repo, repo));
m = write_run_manifest(tmp, get_git_provenance(repo), p, run);
assert(numel(m.git.commit) == 40 && ~m.git.dirty);
rmdir(repo, 's');
rmdir(tmp, 's');

%% Error: no hypothesis (missing or blank)
tmp = tempname(); mkdir(tmp);
bad = rmfield(run, 'hypothesis');
try, write_run_manifest(tmp, get_git_provenance(tmp), p, bad); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'write_run_manifest:hypothesis')); end
bad.hypothesis = '  ';
try, write_run_manifest(tmp, get_git_provenance(tmp), p, bad); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'write_run_manifest:hypothesis')); end
rmdir(tmp, 's');

