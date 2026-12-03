%% ========================================================================
% FILE:         tests/science/test_seed_determinism.m
% ROLE:         Verify bitwise-identical trajectories for identical params + seed, and divergence for a different seed (avascular and with angiogenesis: Gate 2).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — reproducibility check (CLAUDE.md section 4)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/engine/init_simulation_state.m, src/engine/step_simulation.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
nsteps = 40;                                   % 20 h: divisions, mechanics and RNG draws all exercised

%% Same seed -> bitwise identical state
s1 = init_simulation_state(p); for k = 1:nsteps, s1 = step_simulation(s1, p); end
s2 = init_simulation_state(p); for k = 1:nsteps, s2 = step_simulation(s2, p); end
assert(size(s1.cells.pos, 1) > size(init_simulation_state(p).cells.pos, 1));   % cells divided
assert(isequaln(s1, s2));                      % isequaln: NaN placeholders (Q, pressure) compare equal
fprintf('Determinism: %d cells, isequaln over %d steps = true\n', size(s1.cells.pos, 1), nsteps);

%% Different seed -> different trajectory
q = p; q.seed = uint32(2);
s3 = init_simulation_state(q); for k = 1:nsteps, s3 = step_simulation(s3, q); end
assert(~isequal(s1.cells.pos, s3.cells.pos));

%% Gate 2: bitwise reproducibility with angiogenesis on (sprouting, migration, anastomosis, pruning draw random numbers)
g = p; g.vasc.p_sprout = 50; g.abm.R0 = 0.3;    % hypoxic core (O2 diffusion length ~95 um) secretes VEGF; strong sprouting
g.pde.k_reg = Inf;                              % immediate host regression: with co-option (1/7 d) a 0.3 mm spheroid is not hypoxic within 20 h, so no sprouts
a1 = init_simulation_state(g); for k = 1:nsteps, a1 = step_simulation(a1, g); end
a2 = init_simulation_state(g); for k = 1:nsteps, a2 = step_simulation(a2, g); end
ns = nnz(~a1.vessels.nodes.is_parent);
assert(ns > 0);                                 % sprouts formed
assert(isequaln(a1, a2));                       % identical params + seed: identical cells, fields and vessel graph
h = g; h.seed = uint32(2);
a3 = init_simulation_state(h); for k = 1:nsteps, a3 = step_simulation(a3, h); end
assert(~isequaln(a1.vessels, a3.vessels));      % a different seed grows a different network
fprintf('Determinism with angiogenesis: %d sprout nodes, isequaln over %d steps = true\n', ns, nsteps);
