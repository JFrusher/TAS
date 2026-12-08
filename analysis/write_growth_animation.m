function write_growth_animation(snapshots, params, out_gif, delay_s)
%% ========================================================================
% FILE:         analysis/write_growth_animation.m
% ROLE:         Write an animated GIF of the tumour and vessel network, one frame per recorded snapshot.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization of recorded state
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   recorded snapshots and params (results/runs/<run_id>/snapshots.mat)
%   - Downstream Callers:analysis/build_readme_assets.m
%   - Coupled Modules:   analysis/draw_tumour_vessels.m
%   - Verification Test: tests/unit/test_readme_assets.m
%
% INPUTS:       snapshots — struct array; params — the run's params; out_gif — path; delay_s [s] — frame delay
% OUTPUTS:      out_gif (loops forever), compressed with ImageMagick `convert -layers Optimize` (Octave's writer does
%               not compress: 9.9 MB -> 181 KB for run 45; researcher decision 2026-12-02); errors if convert fails. Frames are rendered at 100 dpi and mapped to a 224-colour palette (GIF limit
%               256) to keep the file small; snapshot spacing
%               is the run's snapshot_interval (48 h in runs 40-45), so motion is coarse.
% ========================================================================
tmp = [tempname() '.png'];
for k = 1:numel(snapshots)
    f = figure('visible', 'off', 'position', [0 0 520 540]);
    draw_tumour_vessels(snapshots(k), params);
    title(sprintf('t = %g h   %d cells', snapshots(k).t, size(snapshots(k).cells.pos, 1)));
    xlabel('x [mm]'); ylabel('y [mm]'); set(findall(f, '-property', 'FontSize'), 'FontSize', 11);
    print(f, tmp, '-dpng', '-r100'); close(f);
    [ind, map] = quantize_to_palette(imread(tmp));
    if k == 1
        imwrite(ind, map, out_gif, 'gif', 'DelayTime', delay_s, 'LoopCount', Inf);
    else
        imwrite(ind, map, out_gif, 'gif', 'WriteMode', 'append', 'DelayTime', delay_s);
    end
end
delete(tmp);
[st, msg] = system(sprintf('convert "%s" -layers Optimize "%s"', out_gif, out_gif));   % Octave writes uncompressed GIFs
if st ~= 0, error('write_growth_animation:compress', 'ImageMagick convert failed: %s', msg); end
end

function [ind, map] = quantize_to_palette(I)
% GIF holds at most 256 colours: the figure's exact colours (white, black, state and vessel colours from
% draw_tumour_vessels) plus a 6x6x6 cube for antialiased edges; each pixel goes to the nearest entry.
[g1, g2, g3] = ndgrid(0:0.2:1); cube = [g1(:), g2(:), g3(:)];
key = [1 1 1; 0 0 0; [0 158 115; 230 159 0; 90 90 90] / 255; 0.85 0.6 0.7; 0.8 0 0.2; 0.45 0 0.1];
map = [key; cube];
px = double(reshape(I, [], 3)) / 255; best = inf(rows(px), 1); idx = ones(rows(px), 1);
for k = 1:rows(map)
    d = sum((px - map(k, :)).^2, 2); b = d < best; best(b) = d(b); idx(b) = k;
end
ind = uint8(reshape(idx - 1, rows(I), columns(I)));
end
