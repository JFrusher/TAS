%% ========================================================================
% FILE:         tests/unit/test_project_cells_to_grid.m
% ROLE:         Unit-test every branch and edge case of src/abm/project_cells_to_grid.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/project_cells_to_grid.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
d = p.domain;
c.pos = [0.011, 0.011; 0.015, 0.015; 0.5, 0.5];
c.state = uint8([1; 2; 3]);
c.radius = [0.01; 0.01; 0.005];
c.sigma = [100; 0; 50];

%% Area deposited to the host grid cell, split by state
g = project_cells_to_grid(c, p);
a = pi * 0.01^2 / d.dx^2;
assert(abs(g.phi_total(1, 1) - 2 * a) < 1e-12);
assert(abs(g.phi_viable(1, 1) - 2 * a) < 1e-12);
assert(abs(g.phi_hyp(1, 1) - a) < 1e-12);
assert(abs(g.sigma(1, 1) - 100 * a) < 1e-9);
assert(g.phi_viable(26, 26) == 0 && g.phi_total(26, 26) > 0);   % necrotic: area but no uptake
assert(abs(sum(g.phi_total(:)) - sum(pi * c.radius.^2) / d.dx^2) < 1e-12);

%% Error: cell outside the domain
c.pos(3, :) = [-0.01, 0.5];
try, project_cells_to_grid(c, p); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'project_cells_to_grid:outside')); end
