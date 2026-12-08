function Xn = hba_move(X, xp, t, T, lb, ub)
%HBA_MOVE Digging / honey phases of the honey badger algorithm (Hashim et al. 2022).
[n, d] = size(X); beta = 6; C = 2; alpha = C*exp(-t/T);
S = sum((X - circshift(X, -1, 1)).^2, 2);
di = xp - X; dist2 = sum(di.^2, 2);
I = rand(n,1) .* S ./ (4*pi*dist2 + 1e-12);
F = ones(n,1); F(rand(n,1) > 0.5) = -1;
r = rand(n,1); r3 = rand(n,1); r4 = rand(n,1); r5 = rand(n,1); r7 = rand(n,1);
dig = xp + (F*beta.*I) .* xp + (F.*r3*alpha) .* di .* abs(cos(2*pi*r4) .* (1 - cos(2*pi*r5)));
hon = xp + (F.*r7*alpha) .* di;
Xn = hon; m = r < 0.5; Xn(m,:) = dig(m,:);
Xn = min(max(Xn, lb), ub);
end
