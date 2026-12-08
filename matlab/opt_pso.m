function B = opt_pso(f, lb, ub, n, nfe)
B = opt_budget(nfe); d = numel(lb);
X = lb + rand(n,d).*(ub - lb); V = zeros(n,d); vmax = 0.2*(ub - lb);
[y, B] = opt_eval(f, X, B); P = X; py = y; T = floor(nfe/n); t = 0;
while B.used < B.nfe
    w = 0.9 - 0.5*t/T; [~, ig] = min(py); g = P(ig,:);
    V = w*V + 2*rand(n,d).*(P - X) + 2*rand(n,d).*(g - X);
    V = min(max(V, -vmax), vmax); X = min(max(X + V, lb), ub);
    [y, B] = opt_eval(f, X, B); m = y < py; P(m,:) = X(m,:); py(m) = y(m); t = t + 1;
end
end
