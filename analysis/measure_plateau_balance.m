function M = measure_plateau_balance(H, snaps, params, window)
%% ========================================================================
% FILE:         analysis/measure_plateau_balance.m
% ROLE:         Measure the rim-core balance of one run over a plateau window: size, oxygen depths, birth and death rates.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1972] Greenspan, H. P. (1972). "Models for the growth of a solid tumor by diffusion." Stud. Appl.
%                Math., 51(4), 317-340. DOI: 10.1002/sapm1972514317 | Used for: plateau as rim births balancing
%                losses (here apoptosis in the rim and lysis in the core)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<id>/snapshots.mat (results.history: t, R_eff, n_born, n_died, n_removed,
%                        N_prolif, N_hyp; results.snapshots: t, c, cells.pos); analysis/compute_plateau_sensitivity.m
%                        (the window)
%   - Downstream Callers:analysis/predict_plateau_size.m (calibration at the reference), E5/E5b/E8a evidence
%   - Coupled Modules:   analysis/compute_oxygen_depths.m (depths), src/abm/apply_apoptosis.m (k_apo),
%                        analysis/compute_birth_death_balance.m (older one-snapshot estimate, for runs without counters)
%   - Verification Test: tests/unit/test_measure_plateau_balance.m
%
% INPUTS:       H — history (12 h samples); snaps — snapshots; params — the run's parameters;
%               window — [t_start t_end] [h], e.g. the band-free plateau window
% OUTPUTS:      M — R_mm (mean R_eff), w_mm (rim width R - Rn), x_hyp_mm (depth of c_hyp below the edge),
%               c_edge (mean O2 in the outermost dx), Rn_mm = R - w, beta = Rn^2/(R^2 - Rn^2),
%               births_h, deaths_h, lysed_h (slopes of the cumulative counters) [1/h], viable, prolif (mean
%               counts), b = births_h/viable [1/h], apo_h = k_apo*viable [1/h], n_snap
% ASSUMPTIONS:  Core radius Rn: where the dead fraction of the cells in one-diameter shells about the mean cell
%               position first falls below 0.5 (interpolated between shell centres; an empty shell counts as
%               core). The core's O2 sits at c_nec with no uptake, so an O2 threshold cannot place it. Radial
%               measures assume a near-circular tumour: end the window at the fingering onset. Depths and edge O2
%               are averaged over the snapshots inside the window; counts and rates come from the history.
% ========================================================================
t = [H.t]';
k = t >= window(1) & t <= window(2);
ks = find([snaps.t] >= window(1) & [snaps.t] <= window(2));
if nnz(k) < 3 || isempty(ks)
    error('measure_plateau_balance:window', 'Window %g-%g h holds %d history samples and %d snapshots.', ...
          window(1), window(2), nnz(k), numel(ks));
end
M.R_mm = mean([H(k).R_eff]);
M.births_h = slope(t(k), [H(k).n_born]');
M.deaths_h = slope(t(k), [H(k).n_died]');
M.lysed_h = slope(t(k), [H(k).n_removed]');
M.viable = mean([H(k).N_prolif] + [H(k).N_hyp]);
M.prolif = mean([H(k).N_prolif]);
M.b = M.births_h / M.viable;
M.apo_h = params.abm.k_apo * M.viable;                     % Ref: src/abm/apply_apoptosis.m — constant hazard
d = params.domain;
[X, Y] = meshgrid(((1:d.Nx) - 0.5) * d.dx, ((1:d.Ny) - 0.5) * d.dy);
dw = 2 * params.abm.r_cell;                                    % shells one cell diameter wide
xh = zeros(numel(ks), 1); w = xh; ce = xh;
for j = 1:numel(ks)
    q = snaps(ks(j)); ctr = mean(q.cells.pos, 1); R = H(t == q.t).R_eff;
    xh(j) = compute_oxygen_depths(q.c, d.dx, ctr, R, params.abm.c_hyp);
    r = hypot(X - ctr(1), Y - ctr(2));
    ce(j) = mean(q.c(r >= R - d.dx & r < R));
    nb = ceil(R / dw); bin = floor(hypot(q.cells.pos(:, 1) - ctr(1), q.cells.pos(:, 2) - ctr(2)) / dw) + 1; in = bin <= nb;
    n = accumarray(bin(in), 1, [nb 1]); nd = accumarray(bin(in), double(q.cells.state(in) == 3), [nb 1]);
    f = (nd + (n == 0)) ./ max(n, 1);                         % dead fraction per shell; an empty shell counts as core
    i = find(f < 0.5, 1); Rn = 0;
    if isempty(i), Rn = R; elseif i > 1, Rn = dw * (i - 1.5 + (f(i - 1) - 0.5) / (f(i - 1) - f(i))); end
    w(j) = R - Rn;
end
M.x_hyp_mm = mean(xh); M.w_mm = mean(w); M.c_edge = mean(ce);
M.Rn_mm = M.R_mm - M.w_mm;
M.beta = M.Rn_mm^2 / (M.R_mm^2 - M.Rn_mm^2);
M.n_snap = numel(ks);
end

function s = slope(x, y)
% Least-squares slope of y against x.
x = x - mean(x);
s = sum(x .* (y - mean(y))) / sum(x .^ 2);
end
