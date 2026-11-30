function [state, history] = run_single_simulation(params)
%% ========================================================================
% FILE:         src/engine/run_single_simulation.m
% ROLE:         Run one seeded trajectory to t_end and sample growth metrics every save_interval.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — orchestration
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m, src/engine/init_simulation_state.m,
%                        src/engine/step_simulation.m, src/metrics/compute_growth_metrics.m
%   - Downstream Callers:tests/test_krogh_diffusion_limit.m; Phase 3 experiments/*.m
%   - Coupled Modules:   none
%   - Verification Test: tests/test_krogh_diffusion_limit.m
%
% INPUTS:       params
% OUTPUTS:      state at t_end; history [K x 1] struct array of compute_growth_metrics outputs
% ASSUMPTIONS:  save_interval is a whole multiple of dt_bio.
% ========================================================================
nsteps = round(params.time.t_end / params.time.dt_bio);
every = round(params.time.save_interval / params.time.dt_bio);
state = init_simulation_state(params);
history = compute_growth_metrics(state, params);
for k = 1:nsteps
    state = step_simulation(state, params);
    if mod(k, every) == 0
        history(end + 1, 1) = compute_growth_metrics(state, params); %#ok<AGROW>
    end
end
end
