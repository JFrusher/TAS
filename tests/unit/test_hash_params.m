%% ========================================================================
% FILE:         tests/unit/test_hash_params.m
% ROLE:         Unit-test every branch and edge case of src/sweeps/hash_params.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/hash_params.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

%% Known SHA-256 vector for the serialized struct {"a":1}
assert(strcmp(jsonencode(struct('a', 1)), '{"a":1}'));
assert(strcmp(hash_params(struct('a', 1)), '015abd7f5cc57a2dd94b7590f04ad8084273905ee33ec5cebeae62276a97f862'));

%% Identical params hash identically; any tweak changes the hash
p = default_params();
h = hash_params(p);
assert(ischar(h) && numel(h) == 64 && all(ismember(h, '0123456789abcdef')));
assert(strcmp(h, hash_params(default_params())));
q = p; q.abm.k_lys = q.abm.k_lys * (1 + 1e-12);  assert(~strcmp(h, hash_params(q)));
q = p; q.seed = uint32(2);                        assert(~strcmp(h, hash_params(q)));
