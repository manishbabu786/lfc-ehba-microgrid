function J = mg_robust_cost(code, g, prof)
%MG_ROBUST_COST Mean of J over nominal, 100 ms delay, and M,D -25 %.
P = {mg_params(), mg_params('DELAY',0.10), mg_params('M',0.3,'D',0.0225)};
J = 0;
for i = 1:3, J = J + mg_cost(code, g, prof, P{i}); end
J = J / 3;
end
