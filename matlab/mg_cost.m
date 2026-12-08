function J = mg_cost(code, g, prof, p)
%MG_COST Degradation-aware objective J = ITAE + w * int (du/dt)^2 dt, w = 1e-2
if nargin < 4, p = mg_params(); end
[~, ~, itae, jdu] = mg_simulate(code, g, p, prof.PL, prof.PW, prof.PS, false);
J = itae + 1e-2 * jdu;
end
