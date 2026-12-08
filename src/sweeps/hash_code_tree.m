function h = hash_code_tree(repo_dir, paths)
%% ========================================================================
% FILE:         src/sweeps/hash_code_tree.m
% ROLE:         Return a Git hash of the committed simulation-code trees, so a key changes only when that code changes.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — provenance utility (Git tree hashes; FIPS 180-4 SHA-256 via java.security.MessageDigest)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   the Git repository at repo_dir
%   - Downstream Callers:experiments/run_snapshot_series.m (checkpoint file name)
%   - Coupled Modules:   src/sweeps/code_changed_since.m (same paths guard the record)
%   - Verification Test: tests/unit/test_hash_code_tree.m, tests/science/test_checkpoint_resume.m
%
% INPUTS:       repo_dir — Git repository; paths — cell array of top-level directories, e.g. {'src','config','experiments'}
% OUTPUTS:      h — 64-char hex SHA-256 of `git ls-tree HEAD -- <paths>` (the tree hash of each path at HEAD)
% ASSUMPTIONS:  Hashes HEAD, not the working tree: callers refuse to run with uncommitted code first.
%               Commits that touch only other paths (docs, results, analysis) leave h unchanged.
% ========================================================================
spec = strjoin(cellfun(@(p) ['"' p '"'], paths, 'UniformOutput', false), ' ');
[st, tree] = system(sprintf('git -C "%s" ls-tree HEAD -- %s 2>&1', repo_dir, spec));
if st ~= 0
    error('hash_code_tree:git', 'Could not list the code trees in %s: %s', repo_dir, strtrim(tree));
end
md = javaMethod('getInstance', 'java.security.MessageDigest', 'SHA-256');
bytes = typecast(int8(md.digest(typecast(uint8(['code-tree' char(10) tree]), 'int8'))), 'uint8');   % tag: an empty listing still hashes
h = lower(reshape(dec2hex(bytes, 2).', 1, []));
end
