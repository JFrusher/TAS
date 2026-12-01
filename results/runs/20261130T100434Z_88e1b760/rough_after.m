addpath(genpath('/home/user/TAS/src')); addpath('/home/user/TAS/config');
S = getenv('S'); p = default_params();
for f = {'runD_end.mat', 'budget_end.mat'}
  load([S '/' f{1}]); if exist('s', 'var') && ~strcmp(f{1}, 'budget_end.mat'), st = s; else, st = state; end
  c = st.cells; ctr = mean(c.pos, 1); d = c.pos - ctr; th = atan2(d(:,2), d(:,1)); rr = hypot(d(:,1), d(:,2));
  bin = min(floor((th + pi) / (2*pi) * 72) + 1, 72); Re = zeros(72, 1);
  for b = 1:72, Re(b) = prctile(rr(bin == b), 95); end
  per = sum(hypot(diff([Re; Re(1)] .* cos(((1:73)' - 0.5) * 2*pi/72 - pi)), diff([Re; Re(1)] .* sin(((1:73)' - 0.5) * 2*pi/72 - pi))));
  printf('%-15s t=%5.0f  R_edge mean %.3f std %.3f  perimeter/(2 pi Rmean) = %.2f\n', f{1}, st.t, mean(Re), std(Re), per / (2*pi*mean(Re)));
end
