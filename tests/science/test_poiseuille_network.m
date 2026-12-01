%% ========================================================================
% FILE:         tests/science/test_poiseuille_network.m
% ROLE:         Gate 2 science check: flow conservation (Kirchhoff) at every junction of a random network, and inflow = outflow.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] App. A.3 — mass conservation at every non-boundary node with Poiseuille segments, Eq. (18)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/solve_vessel_flow.m, src/vasculature/compute_blood_viscosity.m, tests/helpers/make_vessel_graph.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
%
% PARAMETERS & UNITS:
%   - 10 x 10 lattice, spacing 0.1 mm, radii U(3, 12) um, 10 % of segments closed; inlet corner 25 mmHg,
%     outlet corner 15 mmHg ([Owen2009] Table 3 values). Tolerance 1e-10 of the largest flow.
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = default_params(); rng(11, 'twister');
[I, J] = ndgrid(1:10, 1:10); id = reshape(1:100, 10, 10); pos = 0.1 * [I(:), J(:)];
E = [reshape(id(1:end - 1, :), [], 1), reshape(id(2:end, :), [], 1); reshape(id(:, 1:end - 1), [], 1), reshape(id(:, 2:end), [], 1)];
r = 1e-3 * (3 + 9 * rand(size(E, 1), 1)); r(rand(size(r)) < 0.1) = 0;
v = solve_vessel_flow(make_vessel_graph(pos, E, r), [1 100], [25 15] * 133.322, p);
net = accumarray(E(:, 1), -v.edges.Q, [100 1]) + accumarray(E(:, 2), v.edges.Q, [100 1]);   % inflow - outflow per node
scale = max(abs(v.edges.Q));
inner = setdiff(find(~isnan(v.nodes.pressure)), [1 100]);
fprintf('Poiseuille network: max |net flow| at %d junctions = %.2e of max |Q|; inflow %.4e, outflow %.4e mm^3/s\n', ...
        numel(inner), max(abs(net(inner))) / scale, -net(1), net(100));
assert(max(abs(net(inner))) < 1e-10 * scale);           % Kirchhoff at every junction
assert(abs(-net(1) - net(100)) < 1e-10 * scale && -net(1) > 0);   % what enters leaves
P = v.nodes.pressure(~isnan(v.nodes.pressure));
assert(all(P <= 25 * 133.322 + 1e-9) && all(P >= 15 * 133.322 - 1e-9));   % maximum principle
