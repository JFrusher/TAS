function set_sim_rng(seed)
%% ========================================================================
% FILE:         src/engine/set_sim_rng.m
% ROLE:         Seed the global RNG deterministically for one simulation run.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure numerical utility (CLAUDE.md section 4, deterministic seeding)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m (seed)
%   - Downstream Callers:src/engine/init_simulation_state.m
%   - Coupled Modules:   every rand() call in src/abm/
%   - Verification Test: tests/test_seed_determinism.m
%
% INPUTS:       seed [uint32]
% OUTPUTS:      none (global RNG state)
% ASSUMPTIONS:  Mersenne Twister; all stochastic modules draw from this one stream in a fixed order.
% ========================================================================
rng(double(seed), 'twister');
end
