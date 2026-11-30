function git = get_git_provenance(repo_dir)
%% ========================================================================
% FILE:         src/sweeps/get_git_provenance.m
% ROLE:         Report the commit, branch and dirty state of the Git worktree at repo_dir.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — provenance utility (CLAUDE.md section 5, result provenance)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   caller-supplied repo_dir; system git executable
%   - Downstream Callers:src/sweeps/write_run_manifest.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_get_git_provenance.m
%
% INPUTS:       repo_dir — path inside (or outside) a Git worktree
% OUTPUTS:      git.commit, git.short_commit, git.branch (char; "unknown" if unavailable),
%               git.dirty (logical; true if uncommitted changes OR not a worktree)
% ASSUMPTIONS:  Outside a worktree, or with no commits, the run cannot be tied to a clean
%               commit, so it is flagged dirty rather than silently trusted.
% ========================================================================
git.commit       = run_git(repo_dir, 'rev-parse HEAD');
git.short_commit = run_git(repo_dir, 'rev-parse --short HEAD');
git.branch       = run_git(repo_dir, 'rev-parse --abbrev-ref HEAD');
[st, out] = system(sprintf('git -C "%s" status --porcelain 2>&1', repo_dir));
git.dirty = st ~= 0 || ~isempty(strtrim(out)) || strcmp(git.commit, 'unknown');
end

function s = run_git(repo_dir, args)
[st, out] = system(sprintf('git -C "%s" %s 2>&1', repo_dir, args));
s = strtrim(out);
if st ~= 0
    s = 'unknown';
end
end
