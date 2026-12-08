%% ========================================================================
% FILE:         tests/science/test_o2_cell_cycle.m
% ROLE:         Check a cell held at constant O2 c divides after T_cycle*(c+K_cyc)/c*c_blood/(c_blood+K_cyc).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — checks the assumed cycle-speed law (RESEARCH_PLAN 1.2, [Assumed — Phase Sweep Range])
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/update_cell_states.m, src/abm/divide_cells.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   tests/unit/test_update_cell_states.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); a = p.abm; dt = p.time.dt_bio; K = a.K_cyc;
for cval = [0.3, 0.5, 1.0]
    c = cval * ones(p.domain.Ny, p.domain.Nx);
    cells = struct('pos', [0.5 0.5], 'state', uint8(1), 'age', 0, 'hyp_time', 0, 'radius', a.r_cell, 'sigma', 0);
    t = 0;
    while numel(cells.state) == 1
        cells = divide_cells(update_cell_states(cells, c, p), p); t = t + dt;
        assert(t < 10 * a.T_cycle);
    end
    Td = a.T_cycle * (cval + K) / cval * p.pde.c_blood / (p.pde.c_blood + K);
    fprintf('c = %.1f: divided at %.2f h, predicted %.2f h\n', cval, t, Td);
    assert(t >= Td - 1e-9 && t < Td + dt);                       % first step on or after the predicted time
end
