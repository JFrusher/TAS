%% ========================================================================
% FILE:         tests/unit/test_step_simulation.m
% ROLE:         Unit-test every branch and edge case of src/engine/step_simulation.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/engine/step_simulation.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();

%% One step advances time and keeps all fields valid
s0 = init_simulation_state(p);
s1 = step_simulation(s0, p);
assert(s1.t == p.time.dt_bio && s1.step == 1);
assert(min(s1.fields.v(:)) >= 0 && min(s1.fields.c(:)) >= 0);
assert(all(s1.fields.host_bed(:) <= s0.fields.host_bed(:)));   % regression is irreversible
n = size(s1.cells.pos, 1);
fn = fieldnames(s1.cells);
for k = 1:numel(fn), assert(size(s1.cells.(fn{k}), 1) == n); end
