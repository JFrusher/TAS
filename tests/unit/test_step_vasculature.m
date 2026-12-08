%% ========================================================================
% FILE:         tests/unit/test_step_vasculature.m
% ROLE:         Unit test: one vascular step — pressure falling from inlet to outlet along each parent, ageing, no RNG use when sprouting is off, sprouting when on.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — orchestration test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/engine/step_vasculature.m, src/vasculature/init_host_vessels.m, src/abm/project_cells_to_grid.m,
%                        tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); d = p.domain; ny = d.Ny;
v0 = init_host_vessels(p);
grid = struct('sigma', zeros(d.Ny, d.Nx), 'phi_total', zeros(d.Ny, d.Nx));
V = zeros(d.Ny, d.Nx);
rng(5, 'twister'); r0 = rand(1, 3); rng(5, 'twister');
v = step_vasculature(v0, V, grid, p);
assert(isequal(rand(1, 3), r0));                          % sprouting off, no tips: no random numbers drawn
P_lin = p.vasc.P_in + (p.vasc.P_out - p.vasc.P_in) * (0:ny - 1)' / (ny - 1);   % uniform segments: linear drop, y = 0 inlet
assert(max(abs(v.nodes.pressure - repmat(P_lin, numel(p.vasc.x_parent), 1))) < 1e-9);
assert(all(v.edges.age == p.time.dt_bio) && numel(v.edges.node_a) == numel(v0.edges.node_a));
p.vasc.p_sprout = 1e6; [X, ~] = meshgrid(((1:d.Nx) - 0.5) * d.dx); V = 0.1 + 0.2 * X;
rng(6, 'twister'); w = step_vasculature(v0, V, grid, p);
assert(numel(w.nodes.id) > numel(v0.nodes.id) && any(w.nodes.is_tip));   % sprouts started (and their tips moved)
S = grid; S.sigma(:) = 2 * p.vasc.sigma_collapse; S.phi_total(:) = 1;   % whole domain compressed above sigma_collapse
rng(6, 'twister'); c = step_vasculature(v0, V, S, p);
assert(all(c.edges.r_eff == 0 | ismember((1:numel(c.edges.node_a))', numel(v0.edges.node_a) + 1:numel(c.edges.node_a))));   % parents collapsed
assert(numel(c.nodes.id) == numel(v0.nodes.id));          % compressed vessels cannot sprout
