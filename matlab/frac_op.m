function op = frac_op(alpha, dt)
%FRAC_OP Discrete state-space realisation of s^alpha (Oustaloup, [1e-3,1e2] rad/s, N=5).
%  Cascade of first-order lead-lag sections, each discretised exactly (ZOH).
%  Use: [y, x] = frac_step(op, x, u)
wb = 1e-3; wh = 1e2; N = 5; k = -N:N; r = wh/wb;
z = wb * r.^((k + N + 0.5 - alpha/2) / (2*N + 1));
p = wb * r.^((k + N + 0.5 + alpha/2) / (2*N + 1));
K = wh^alpha;
c = z - p; a = exp(-p*dt); b = (1 - a)./p; n = numel(p);
A = diag(a); B = b(:);
for i = 2:n
    A(i, 1:i-1) = b(i) * c(1:i-1);      % section i is driven by output of section i-1
end
op.A = A; op.B = B; op.C = K * c; op.D = K; op.n = n;
end
