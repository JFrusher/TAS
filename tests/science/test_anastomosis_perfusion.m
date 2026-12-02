%% ========================================================================
% FILE:         tests/science/test_anastomosis_perfusion.m
% ROLE:         Integration check (Phase 2): a sprout grows from an artery up a VEGF gradient, fuses with a vein, and the new loop carries flow.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Sect. 2.2 — blind sprouts carry no flow; anastomosis makes them perfusable; Poiseuille network App. A.3
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/{init_host_vessels, initiate_sprouts, migrate_tips, resolve_anastomosis, solve_vessel_flow}.m,
%                        tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
%
% PARAMETERS & UNITS:
%   - Artery (left parent, both ends 25 mmHg) and vein (right parent, both ends 15 mmHg) 0.8 mm apart; VEGF rising
%     linearly to the vein; one sprout from the artery mid-point; default motility and chemotaxis.
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); d = p.domain; mmHg = 133.322; [X, ~] = meshgrid(((1:d.Nx) - 0.5) * d.dx);
V = 0.5 * X;                                               % default chi_tip: drift 0.13 mm/h towards the vein
v = init_host_vessels(p); ny = d.Ny;
bc = [1, ny, ny + 1, 2 * ny]; P = [25 25 15 15] * mmHg;   % artery ends, vein ends
v = solve_vessel_flow(v, bc, P, p);
mid = round(ny / 2); v.nodes.is_tip(:) = false; v0 = v; nv = numel(v0.edges.node_a);
for seed = 1:10                                            % first seed whose sprout reaches the vein (others self-loop)
    v = add_vessel_segment(v0, mid, v0.nodes.pos(mid, :) + [d.dx 0], p.vasc.r_sprout);   % one sprout from the artery
    rng(seed, 'twister'); fused = false; blind_max = 0;
    for it = 1:400
        v = migrate_tips(v, V, p);
        v = resolve_anastomosis(v, p);
        v = solve_vessel_flow(v, bc, P, p);
        sprout = nv + 1:numel(v.edges.node_a);
        if any(v.nodes.is_tip), blind_max = max(blind_max, max(abs(v.edges.Q(sprout)))); else, fused = true; break; end
    end
    tg = v.edges.node_b(end); vein = fused && v.nodes.is_parent(tg) && v.nodes.pos(tg, 1) > 0.5;
    if vein, break; end                                    % fused onto the vein itself
end
net = accumarray(v.edges.node_a, -v.edges.Q, [numel(v.nodes.id) 1]) + accumarray(v.edges.node_b, v.edges.Q, [numel(v.nodes.id) 1]);
inner = setdiff(find(~isnan(v.nodes.pressure)), bc);
fprintf('Anastomosis (seed %d): fused after %d steps (%g h), %d sprout segments; blind sprout max |Q| %.1e mm^3/s; loop flow %.3e mm^3/s; Kirchhoff %.1e\n', ...
        seed, it, it * p.time.dt_bio, numel(sprout), blind_max, abs(v.edges.Q(sprout(1))), max(abs(net(inner))) / max(abs(v.edges.Q)));
assert(vein);                                              % a sprout reached the vein and fused
assert(blind_max < 1e-10 * abs(v.edges.Q(sprout(1))));   % before fusion: no flow in the blind sprout (vs the loop flow after)
assert(all(v.edges.Q(sprout(1)) > 0));                     % after: flow leaves the artery through the sprout
assert(max(abs(net(inner))) < 1e-10 * max(abs(v.edges.Q)));   % conserved at every junction of the new network
