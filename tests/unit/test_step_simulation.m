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
c = s1.counts;
assert(n == size(s0.cells.pos, 1) + c.born - c.removed);                % counts balance the cell number

s0.cells.age(:) = p.abm.T_cycle;                                        % every proliferating cell divides this step
s0.cells.state(1) = 3; s0.cells.radius(1) = 0.5 * p.abm.r_min_frac * p.abm.r_cell;   % one necrotic cell lyses
s2 = step_simulation(s0, p);
c = s2.counts;
assert(c.born == nnz(s2.cells.state == 1 & s2.cells.age == 0) / 2 && c.born > 0 && c.removed >= 1);
assert(size(s2.cells.pos, 1) == size(s0.cells.pos, 1) + c.born - c.removed);
assert(c.died == 1 + nnz(s2.cells.state == 3) - nnz(s0.cells.state == 3));   % one necrotic cell lysed away, the rest stayed
q = p; q.abm.c_nec = 2 * q.pde.c_blood; q.abm.k_apo = 0;                                % every live cell is anoxic
s3 = s0; s3.cells.hyp_time(:) = 0; s3.cells.state(2) = 2; s3.cells.hyp_time(2) = q.abm.T_nec - q.time.dt_bio / 2;
c3 = step_simulation(s3, q).counts;
assert(c3.died == 1);                                                 % only cell 2 crosses T_nec this step
