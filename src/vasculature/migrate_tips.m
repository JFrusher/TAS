function vessels = migrate_tips(vessels, v_field, params)
%% ========================================================================
% FILE:         src/vasculature/migrate_tips.m
% ROLE:         Move every sprout tip one step of a VEGF-biased random walk, extending its sprout by one segment.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Owen et al. (2009). J Math Biol 58(4-5):689-721. DOI: 10.1007/s00285-008-0213-z
%                | Used for: tip random walk biased up the VEGF gradient, Eq. (8); endothelial motility D = 53.3 um^2/min
%                (Table 4); an endothelial cell left at every site the tip visits ("snail trail")
%   - [Anderson1998] Anderson & Chaplain (1998). Bull Math Biol 60(5):857-899. DOI: 10.1006/bulm.1998.0042
%                | Used for: chemotactic tip migration as drift up the TAF gradient plus random motility (not read in full)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/step_vegf_pde.m (v_field), src/vasculature/initiate_sprouts.m (tips), src/vasculature/add_vessel_segment.m
%   - Downstream Callers:Phase 2 step 2.9 coupling (planned); followed by src/vasculature/resolve_anastomosis.m
%   - Coupled Modules:   src/vasculature/prune_vessels.m (unconnected sprouts are unperfused and pruned after T_prune)
%   - Verification Test: tests/unit/test_migrate_tips.m
%
% INPUTS:       vessels graph; v_field [Ny x Nx] VEGF [-]; params.vasc.{D_tip [mm^2/h], chi_tip [mm^2/h], r_sprout [mm]},
%               params.time.dt_bio [h], params.domain
% OUTPUTS:      vessels with each tip moved by dx = chi grad(v) dt + sqrt(2 D_tip dt) xi (xi standard normal, 2D),
%               via a new segment from the old tip node to the new tip node
% ASSUMPTIONS:  Off-lattice continuum limit of [Owen2009] Eq. (8) (drift = chemotaxis, diffusion = random motility);
%               crowding terms omitted. grad(v) from central differences at the tip's pixel. A step that would leave
%               the domain is not taken. Tips processed in node order, one randn draw per tip: deterministic per seed.
%
% PARAMETERS & UNITS:
%   - D_tip: tip random motility [mm^2/h]; chi_tip: chemotactic coefficient [mm^2/h per unit v]
% ========================================================================
tips = find(vessels.nodes.is_tip);
if isempty(tips), return; end
q = params.vasc; d = params.domain; dt = params.time.dt_bio;
[gx, gy] = gradient(v_field, d.dx, d.dy);
xi = randn(numel(tips), 2);
for k = 1:numel(tips)
    x = vessels.nodes.pos(tips(k), :);
    px = sub2ind([d.Ny, d.Nx], floor(x(2) / d.dy) + 1, floor(x(1) / d.dx) + 1);
    y = x + q.chi_tip * [gx(px), gy(px)] * dt + sqrt(2 * q.D_tip * dt) * xi(k, :);   % Ref: [Owen2009], Eq. (8), continuum limit
    if all(y > 0) && y(1) < d.Lx && y(2) < d.Ly
        vessels = add_vessel_segment(vessels, tips(k), y, q.r_sprout);
    end
end
end
