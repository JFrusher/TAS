%% ========================================================================
% FILE:         tests/unit/test_apply_lysis_drift.m
% ROLE:         Unit-test every branch and edge case of src/abm/apply_lysis_drift.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/apply_lysis_drift.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

%% Nothing lost: positions unchanged
pos = [0 0; 1 0; -1 0; 0 1; 0 -1] + 2;
lost.pos = zeros(0, 2); lost.area = zeros(0, 1);
assert(isequal(apply_lysis_drift(pos, lost), pos));

%% Area lost at the centre: r'^2 = r^2 - A/pi for every outer cell; centre cell stays
lost.pos = [2 2]; lost.area = 0.36 * pi;
q = apply_lysis_drift(pos, lost);
assert(norm(q(1, :) - [2 2]) < 1e-12);
assert(max(abs(sqrt(sum((q(2:end, :) - 2).^2, 2)) - sqrt(1 - 0.36))) < 1e-12);

%% Loss outside a cell's radius does not move it; loss bigger than its disk maps it to the centre
pos = [0 0; 0.5 0; -0.5 0; 2 0; -2 0] + 5;
lost.pos = [5 + 1, 5; 5 - 1, 5]; lost.area = [0.5; 0.5];
q = apply_lysis_drift(pos, lost);
assert(isequal(q(1:3, :), pos(1:3, :)));
assert(abs(norm(q(4, :) - 5) - sqrt(4 - 1 / pi)) < 1e-12);
lost.pos = [5 5]; lost.area = 20;                % > pi*2^2
q = apply_lysis_drift(pos, lost);
assert(all(abs(q(4:5, 1) - 5) < 1e-12));
