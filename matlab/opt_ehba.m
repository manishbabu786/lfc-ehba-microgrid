function B = opt_ehba(f, lb, ub, n, nfe, jr)
%OPT_EHBA Enhanced honey badger algorithm:
% (i) tent-chaotic + opposition-based initialisation, (ii) HBA moves with greedy
% selection, (iii) quasi-opposition generation jumping, (iv) Levy-flight elite
% refinement with worst-replacement. All evaluations count toward the budget.
if nargin < 6, jr = 0.25; end
B = opt_budget(nfe); d = numel(lb);
z = rand(n,d);
for i = 1:10, z = (z < 0.7).*(z/0.7) + (z >= 0.7).*((1 - z)/0.3); end
z = min(max(z, 1e-6), 1 - 1e-6);
X0 = lb + z.*(ub - lb); A = [X0; lb + ub - X0];
[ya, B] = opt_eval(f, A, B); [~, o] = sort(ya); X = A(o(1:n),:); y = ya(o(1:n));
T = max(1, floor(nfe/(n*(1 + jr) + 1))); t = 0;
while B.used < B.nfe
    [~, ib] = min(y); Xn = hba_move(X, X(ib,:), t, T, lb, ub);
    [yn, B] = opt_eval(f, Xn, B); m = yn < y; X(m,:) = Xn(m,:); y(m) = yn(m);
    if B.used >= B.nfe, break; end
    if rand < jr
        lo = min(X,[],1); hi = max(X,[],1); c = (lo + hi)/2; xo = lo + hi - X;
        Q = min(max(c + (xo - c).*rand(n,d), lb), ub);
        [yq, B] = opt_eval(f, Q, B); m = yq < y; X(m,:) = Q(m,:); y(m) = yq(m);
        if B.used >= B.nfe, break; end
    end
    [~, ib] = min(y); step = 0.05*(1 - t/T)^2 + 1e-4;
    xl = min(max(X(ib,:) + step*levy(d).*(ub - lb), lb), ub);
    [yl, B] = opt_eval(f, xl, B);
    if yl < y(ib)
        X(ib,:) = xl; y(ib) = yl;
    elseif B.used < B.nfe
        [~, iw] = max(y); xw = min(max(X(ib,:) + 10*step*levy(d).*(ub - lb), lb), ub);
        [yw, B] = opt_eval(f, xw, B);
        if yw < y(iw), X(iw,:) = xw; y(iw) = yw; end
    end
    t = t + 1;
end
end

function s = levy(d)
b = 1.5;
sig = (gamma(1+b)*sin(pi*b/2) / (gamma((1+b)/2)*b*2^((b-1)/2)))^(1/b);
s = randn(1,d)*sig ./ abs(randn(1,d)).^(1/b);
end
