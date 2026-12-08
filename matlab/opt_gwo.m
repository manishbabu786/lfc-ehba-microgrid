function B = opt_gwo(f, lb, ub, n, nfe)
B = opt_budget(nfe); d = numel(lb);
X = lb + rand(n,d).*(ub - lb); [y, B] = opt_eval(f, X, B); T = floor(nfe/n); t = 0;
while B.used < B.nfe
    [~, o] = sort(y); a = 2 - 2*t/T; Xn = zeros(n,d);
    for k = 1:3
        L = X(o(k),:); A = 2*a*rand(n,d) - a; C = 2*rand(n,d);
        Xn = Xn + L - A.*abs(C.*L - X);
    end
    X = min(max(Xn/3, lb), ub); [y, B] = opt_eval(f, X, B); t = t + 1;
end
end
