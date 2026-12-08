function m = mg_metrics(code, g, prof, p)
%MG_METRICS Performance indices used in the manuscript tables.
if nargin < 4, p = mg_params(); end
[o, ise, itae, jdu] = mg_simulate(code, g, p, prof.PL, prof.PW, prof.PS, true);
t = prof.t(:)'; df = o(1,:);
m.J = itae + 1e-2*jdu; m.ISE = ise; m.ITAE = itae; m.IAE = sum(abs(df))*0.01;
m.OS = max(df); m.US = min(df); m.EVramp = sqrt(jdu / t(end));
m.ts20 = settle(t, df, 20, 40); m.ts40 = settle(t, df, 40, 60);
m.out = o;
end
function ts = settle(t, df, t0, t1)
k = find(t >= t0 & t < t1 & abs(df) > 0.002, 1, 'last');
if isempty(k), ts = 0; else, ts = t(k) - t0; end
end
