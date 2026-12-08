function prof = make_scenario(k, seed)
%MAKE_SCENARIO Generate scenario k (1-3) with MATLAB's own random stream.
% Deterministic parts are identical to profiles.mat; the noise realisation differs
% from the Python run because the RNGs differ. Used for the Monte Carlo study.
dt = 0.01; t = (0:dt:80-dt)'; prof.t = t;
st = @(lv) stepsum(t, lv);
PL = st([5 0.10; 20 0.25; 40 0.05; 60 0.15]); PW = zeros(size(t)); PS = zeros(size(t));
if k >= 2
    PW = st([30 -0.08; 50 -0.03]) + ou(t, seed, 0.03, 2.0);
end
if k >= 3
    PS = interp1([0 45 50 65 70 80], [0 0 -0.12 -0.12 0 0], t) + ou(t, seed+100, 0.01, 0.5);
    PL = PL + ou(t, seed+200, 0.01, 1.0);
end
prof.PL = PL; prof.PW = PW; prof.PS = PS;
end

function y = stepsum(t, lv)
y = zeros(size(t));
for i = 1:size(lv,1), y(t >= lv(i,1)) = lv(i,2); end
end

function x = ou(t, seed, sigma, tau)
rng_set(seed); dt = t(2) - t(1); a = exp(-dt/tau);
w = randn(size(t)) * sigma * sqrt(1 - a^2); x = zeros(size(t));
for k = 2:numel(t), x(k) = a*x(k-1) + w(k); end
end
