%% ========================================================================
% FILE:         tests/unit/test_save_checkpoint.m
% ROLE:         Unit test: save_checkpoint creates the folder, round-trips the struct, overwrites an older
%               checkpoint, leaves no temporary file, and rejects a non-struct.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — test of an I/O utility
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   experiments/save_checkpoint.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   experiments/run_snapshot_series.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root, 'experiments'));
d = fullfile(tempname(), 'checkpoints'); f = fullfile(d, 'a.mat');
ck = struct('k', 4, 'state', struct('t', 2, 'x', [1 2; 3 4]), 'snaps', {{1, 'b'}});
save_checkpoint(f, ck);
L = load(f); assert(isequal(L, ck));
ck.k = 8; save_checkpoint(f, ck);
L = load(f); assert(L.k == 8);
assert(exist([f '.tmp'], 'file') == 0);
try
    save_checkpoint(f, 3); error('no error');
catch err
    assert(strcmp(err.identifier, 'save_checkpoint:ck'));
end
rmdir(fileparts(d), 's');
