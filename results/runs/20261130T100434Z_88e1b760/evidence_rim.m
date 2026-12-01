addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
S = getenv('S'); load([S '/runD_end.mat']); p = default_params(); c = s.cells;
ctr = mean(c.pos, 1); d = c.pos - ctr; th = atan2(d(:,2), d(:,1)); rr = hypot(d(:,1), d(:,2));
% edge radius by angle: 95th percentile radius per 5-degree bin
nb = 72; bin = min(floor((th + pi) / (2*pi) * nb) + 1, nb); Redge = zeros(nb, 1);
for b = 1:nb, Redge(b) = prctile(rr(bin == b), 95); end
printf('edge radius by angle: mean %.3f, std %.3f, min %.3f, max %.3f mm (roughness std/mean %.1f%%)\n', ...
  mean(Redge), std(Redge), min(Redge), max(Redge), 100*std(Redge)/mean(Redge));
depth = Redge(bin) - rr;                                         % distance inward from local edge
L = sqrt(p.pde.D_c / p.pde.k_uptake_c);
x = ((1:p.domain.Nx) - 0.5) * p.domain.dx; [X, Y] = meshgrid(x); rg = hypot(X - ctr(1), Y - ctr(2));
edge_band = abs(rg - mean(Redge)) < 0.02; ce = mean(s.fields.c(edge_band));
dp_th = L * log(ce / p.abm.c_hyp); w_th = L * acosh(ce / p.abm.c_nec);
printf('edge c = %.3f; L = %.1f um\n', ce, 1e3*L);
printf('prolif depth from local edge: median %.0f um, 90th pct %.0f um  | slab theory delta_p = %.0f um\n', ...
  1e3*median(depth(c.state==1)), 1e3*prctile(depth(c.state==1), 90), 1e3*dp_th);
printf('viable depth (90th pct): %.0f um                               | slab theory w = %.0f um\n', ...
  1e3*prctile(depth(c.state<3), 90), 1e3*w_th);
inside = rg < mean(Redge) - 0.05;
printf('host bed intact inside tumor (r < R_edge - 50um): %.1f%% of grid cells\n', 100*mean(s.fields.host_bed(inside)));
% Greenspan balance with the measured rim, vs slab-theory rim
R = mean(Redge); Ap_meas = nnz(c.state==1) * pi * p.abm.r_cell^2;
printf('prolif area: measured %.3f mm^2 vs slab 2*pi*R*delta_p = %.3f mm^2 (ratio %.1f)\n', Ap_meas, 2*pi*R*dp_th, Ap_meas/(2*pi*R*dp_th));
f = @(R) 2*R*dp_th*log(2)/p.abm.T_cycle - p.abm.k_lys*(R - w_th)^2;
printf('Greenspan R* with slab rim: %.3f mm (D %.2f)\n', fzero(f, [w_th + 1e-6, 5]), 2*fzero(f, [w_th + 1e-6, 5]));
