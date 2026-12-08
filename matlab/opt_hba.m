function B = opt_hba(f, lb, ub, n, nfe)
B = opt_budget(nfe); d = numel(lb);
X = lb + rand(n,d).*(ub - lb); [y, B] = opt_eval(f, X, B); T = floor(nfe/n); t = 0;
while B.used < B.nfe
    [~, ib] = min(y); Xn = hba_move(X, X(ib,:), t, T, lb, ub);
    [yn, B] = opt_eval(f, Xn, B); m = yn < y; X(m,:) = Xn(m,:); y(m) = yn(m); t = t + 1;
end
end
