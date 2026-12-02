function cells = update_cell_states(cells, c, params)
%% ========================================================================
% FILE:         src/abm/update_cell_states.m
% ROLE:         Apply oxygen- and stress-driven phenotype transitions and advance cell timers.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1972] Greenspan (1972). Stud Appl Math 51(4):317-340.
%                DOI: 10.1002/sapm1972514317 | Used for: proliferating / quiescent / necrotic zoning by O2
%   - [HockelVaupel2001] Hockel & Vaupel (2001). JNCI 93(4):266-276.
%                DOI: 10.1093/jnci/93.4.266 | Used for: hypoxic threshold c_hyp
%   - [Helmlinger1997] Helmlinger et al. (1997). Nat Biotechnol 15(8):778-783.
%                DOI: 10.1038/nbt0897-778 | Used for: stress-induced proliferation arrest
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/step_oxygen_pde.m (c), src/abm/compute_solid_stress.m (cells.sigma)
%   - Downstream Callers:src/engine/step_simulation.m
%   - Coupled Modules:   src/abm/divide_cells.m (reads age), src/abm/lyse_necrotic_cells.m, src/abm/apply_apoptosis.m
%   - Verification Test: tests/unit/test_update_cell_states.m, tests/science/test_o2_cell_cycle.m, tests/science/test_krogh_diffusion_limit.m
%
% INPUTS:       cells; c [Ny x Nx] O2 [-]; params
% OUTPUTS:      cells with updated state (1 prolif, 2 hypoxic/quiescent, 3 necrotic), age, hyp_time
% CYCLE SPEED:  age advances by dt*(c/(c+K_cyc))*((c_blood+K_cyc)/c_blood): T_cycle at c_blood, slower as O2 falls
%               (2026-12-02, RESEARCH_PLAN 1.2; K_cyc [-] [Assumed — Phase Sweep Range]); K_cyc = 0 restores a fixed T_cycle
% ASSUMPTIONS:  O2 sampled at the grid cell holding the cell centre. hyp_time resets on
%               re-oxygenation (necrosis needs *sustained* anoxia). Necrosis is irreversible.
% ========================================================================
a = params.abm;
dt = params.time.dt_bio;
d = params.domain;
cx = c(sub2ind([d.Ny, d.Nx], floor(cells.pos(:, 2) / d.dy) + 1, floor(cells.pos(:, 1) / d.dx) + 1));

alive = cells.state ~= 3;
anoxic = alive & cx < a.c_nec;
cells.hyp_time(anoxic) = cells.hyp_time(anoxic) + dt;
cells.hyp_time(alive & ~anoxic) = 0;

necrotic = alive & cells.hyp_time >= a.T_nec;                 % Ref: SPEC 2.3 state 3
prolif = alive & ~necrotic & cx >= a.c_hyp & cells.sigma < a.sigma_arrest;  % Ref: [Greenspan1972], [Helmlinger1997]
cells.state(necrotic) = 3;
cells.state(alive & ~necrotic & ~prolif) = 2;                 % hypoxic or stress-arrested
cells.state(prolif) = 1;
cp = cx(prolif);
cells.age(prolif) = cells.age(prolif) + dt * (cp ./ (cp + a.K_cyc)) * ((params.pde.c_blood + a.K_cyc) / params.pde.c_blood);   % cycle speed c/(c+K_cyc), 1 at c_blood; halts outside state 1
end
