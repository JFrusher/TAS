%% ========================================================================
% FILE:         tests/unit/test_update_cell_states.m
% ROLE:         Unit-test every branch and edge case of src/abm/update_cell_states.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/update_cell_states.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
a = p.abm; dt = p.time.dt_bio;
c = ones(p.domain.Ny, p.domain.Nx);
c(1, 1) = a.c_hyp - 0.01;   c(1, 2) = a.c_nec / 2;   % hypoxic, anoxic cells
pos = @(ix) [(ix - 0.5) * p.domain.dx, 0.5 * p.domain.dy];
cells.pos = [pos(5); pos(5); pos(1); pos(2); pos(2); pos(5); pos(2)];
cells.state = uint8([1; 1; 1; 2; 2; 3; 1]);
cells.age = [1; 1; 1; 1; 1; 1; 1];
cells.hyp_time = [0; 0; 0; 0; a.T_nec - dt; 0; 3];
cells.radius = 0.01 * ones(7, 1);
cells.sigma = [0; 2 * a.sigma_arrest; 0; 0; 0; 0; 0];

%% All branches in one update
o = update_cell_states(cells, c, p);
assert(o.state(1) == 1 && abs(o.age(1) - (1 + dt)) < 1e-12);   % normoxic, unstressed: cycles
assert(o.state(2) == 2 && o.age(2) == 1);                 % stress-arrested: frozen
assert(o.state(3) == 2 && o.hyp_time(3) == 0);            % hypoxic, not anoxic
assert(o.state(4) == 2 && o.hyp_time(4) == dt);           % anoxic: accumulates
assert(o.state(5) == 3);                                  % anoxia reached T_nec: necrotic
assert(o.state(6) == 3 && o.hyp_time(6) == 0);            % necrotic stays necrotic
assert(o.hyp_time(7) == 3 + dt && o.state(7) == 2);       % anoxic prolif -> hypoxic

%% Re-oxygenation resets anoxia timer and restores proliferation
cells2 = cells; cells2.pos(4, :) = pos(5); cells2.hyp_time(4) = 4;
o = update_cell_states(cells2, c, p);
assert(o.hyp_time(4) == 0 && o.state(4) == 1);

% O2-dependent cycle speed (RESEARCH_PLAN 1.2): c/(c+K_cyc), scaled to 1 at c_blood
c3 = c; c3(1, 5) = 0.5;
o = update_cell_states(cells, c3, p);
K = a.K_cyc; assert(K > 0);
assert(abs(o.age(1) - (1 + dt * (0.5 / (0.5 + K)) * (1 + K))) < 1e-12);   % half O2: slower cycle
o = update_cell_states(cells, c, p);
assert(abs(o.age(1) - (1 + dt)) < 1e-12);                                 % at c_blood: full speed
q = p; q.abm.K_cyc = 0;
o = update_cell_states(cells, c3, q);
assert(o.age(1) == 1 + dt);                                               % K_cyc = 0: fixed T_cycle, exactly
