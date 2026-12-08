function B = opt_de(f, lb, ub, n, nfe)
F = 0.5; CR = 0.9; B = opt_budget(nfe); d = numel(lb);
X = lb + rand(n,d).*(ub - lb); [y, B] = opt_eval(f, X, B);
while B.used < B.nfe
    U = X;
    for i = 1:n
        c = setdiff(1:n, i); c = c(randperm(n-1, 3));
        v = X(c(1),:) + F*(X(c(2),:) - X(c(3),:));
        cr = rand(1,d) < CR; cr(randi(d)) = true;
        U(i,cr) = v(cr);
    end
    U = min(max(U, lb), ub); [yu, B] = opt_eval(f, U, B);
    m = yu < y; X(m,:) = U(m,:); y(m) = yu(m);
end
end
