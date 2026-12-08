function m = plot_network_timeseries(S, H, labels, params, out_png)
%% ========================================================================
% FILE:         analysis/plot_network_timeseries.m
% ROLE:         Figure and table of vessel-network observables against time (sprout length, perfused length, tips,
%               independent loops) alongside total cells, one line per run.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — graph counting on recorded state
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   recorded snapshots (vessels.nodes.{pos, is_parent, is_tip}, vessels.edges.{node_a, node_b, Q})
%                        and history (t [h], N_prolif, N_hyp, N_nec)
%   - Downstream Callers:analysis/build_readme_assets.m
%   - Coupled Modules:   analysis/plot_boom_bust.m (D13), analysis/export_figure.m
%   - Verification Test: tests/unit/test_mechanism_assets.m
%
% INPUTS:       S — 1 x n cell of snapshot struct arrays; H — 1 x n cell of history struct arrays; labels — 1 x n;
%               params — the runs' params (vasc.Q_perfused [mm^3/s]); out_png — path
% OUTPUTS:      m(k): t [h], L_sprout, L_perf [mm] (sprout segments = not parent-to-parent; perfused = |Q| > Q_perfused),
%               tips [-], loops [-] (cyclomatic number E - V + C of the whole graph, parents included: each
%               anastomosis adds one); out_png (300 dpi) and .pdf, which plot cells, lengths and loops (tips, at most
%               ~13 against hundreds of loops, are returned but not drawn).
% ========================================================================
col = [0 114 178; 213 94 0; 0 158 115; 204 121 167] / 255;            % Okabe-Ito
n = numel(S); m = struct('t', {}, 'L_sprout', {}, 'L_perf', {}, 'tips', {}, 'loops', {});
for k = 1:n
    s = S{k}; J = numel(s); m(k).t = [s.t]';
    [m(k).L_sprout, m(k).L_perf, m(k).tips, m(k).loops] = deal(zeros(J, 1));
    for j = 1:J
        v = s(j).vessels; e = v.edges; P = v.nodes.pos; V = rows(P);
        par = v.nodes.is_parent(e.node_a) & v.nodes.is_parent(e.node_b);
        L = hypot(P(e.node_a, 1) - P(e.node_b, 1), P(e.node_a, 2) - P(e.node_b, 2));
        fl = abs(e.Q) > params.vasc.Q_perfused;
        A = sparse([e.node_a; e.node_b], [e.node_b; e.node_a], 1, V, V) + speye(V);
        [~, ~, r] = dmperm(A);                                          % blocks of a symmetric matrix = connected components
        m(k).L_sprout(j) = sum(L(~par)); m(k).L_perf(j) = sum(L(~par & fl));
        m(k).tips(j) = nnz(v.nodes.is_tip); m(k).loops(j) = numel(e.node_a) - V + numel(r) - 1;
    end
end
f = figure('visible', 'off', 'position', [0 0 900, 900]);
yl = {'total cells [-]', 'sprout length [mm]', 'loops [-]'};
for p = 1:3
    subplot(3, 1, p); hold on; box on;
    for k = 1:n
        if p == 1
            h = H{k}; plot([h.t], [h.N_prolif] + [h.N_hyp] + [h.N_nec], '-', 'color', col(k, :), 'linewidth', 1.4);
        elseif p == 2
            plot(m(k).t, m(k).L_sprout, '-o', 'color', col(k, :), 'markersize', 3, 'linewidth', 1.4);
            plot(m(k).t, m(k).L_perf, '--', 'color', col(k, :), 'linewidth', 1.2);
        else
            plot(m(k).t, m(k).loops, '-o', 'color', col(k, :), 'markersize', 3, 'linewidth', 1.4);
        end
    end
    ylabel(yl{p}); if p == 3, xlabel('t [h]'); end
end
subplot(3, 1, 1); legend(labels, 'location', 'northwest'); title('Total cells');
subplot(3, 1, 2); title('Sprout length: all (solid), perfused (dashed)');
subplot(3, 1, 3); title('Independent loops E - V + C');
set(findall(f, '-property', 'FontSize'), 'FontSize', 11);
export_figure(f, out_png);
end
