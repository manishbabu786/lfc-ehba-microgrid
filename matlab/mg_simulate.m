function [out, ise, itae, jdu] = mg_simulate(code, g, p, PL, PW, PS, record)
%MG_SIMULATE Discrete-time (dt = 10 ms) LFC simulation of the EV-integrated microgrid.
%  code: 0 PID, 1 TID, 2 FOPID, 3 FO-T2F-PID, 4 proposed FOTD-(1+FOPI)
%  out rows (if record): 1 df, 2 u, 3 P_EV, 4 P_D, 5 P_B+P_F, 6 P_FC, 7 Kn*PT
if nargin < 7, record = true; end
dt = 0.01; n = numel(PL); NDER = 100; adn = exp(-NDER*dt);
[o1, o2, o3] = ctrl_ops(code, g, dt);
x1 = zeros(o1.n,1); x2 = zeros(o2.n,1); x3 = zeros(o3.n,1);
nd = round(p.DELAY/dt); buf = zeros(nd+1,1);
% exact first-order lag coefficients
la = @(T) exp(-dt/T);
aS=la(p.TS); aW=la(p.TW); aAE=la(p.TAE); aFC=la(p.TFC); aD=la(p.TD);
aEV=la(p.TEV); aF=la(p.TF); aB=la(p.TB); aM=exp(-p.D*dt/p.M);
xs=0; xw=0; xae=0; xfc1=0; xfc2=0; xd=0; xev=0; xf=0; xb=0; df=0;
PF=0; PB=0; PD=0; integ=0; dfilt=0; uprev=0;
ise=0; itae=0; jdu=0;
if record, out = zeros(7,n); else, out = []; end
for k = 1:n
    t = (k-1)*dt;
    buf(1:nd) = buf(2:nd+1); buf(nd+1) = df; e = -buf(1);
    switch code
        case 0
            integ = integ + e*dt; dfilt = adn*dfilt + (1-adn)*e; der = NDER*(e - dfilt);
            u = g(1)*e + g(2)*integ + g(3)*der;
        case 1
            integ = integ + e*dt; dfilt = adn*dfilt + (1-adn)*e; der = NDER*(e - dfilt);
            y1 = o1.C*x1 + o1.D*e; x1 = o1.A*x1 + o1.B*e;
            u = g(1)*y1 + g(3)*integ + g(4)*der;
        case 2
            y1 = o1.C*x1 + o1.D*e; x1 = o1.A*x1 + o1.B*e;
            y2 = o2.C*x2 + o2.D*e; x2 = o2.A*x2 + o2.B*e;
            u = g(1)*e + g(2)*y1 + g(4)*y2;
        case 3
            de = o1.C*x1 + o1.D*e; x1 = o1.A*x1 + o1.B*e;
            y = it2flc(g(1)*e, g(2)*de);
            yi = o3.C*x3 + o3.D*y; x3 = o3.A*x3 + o3.B*y;
            yd = o2.C*x2 + o2.D*y; x2 = o2.A*x2 + o2.B*y;
            u = g(3)*y + g(4)*yi + g(5)*yd;
        otherwise
            v1 = o1.C*x1 + o1.D*e; x1 = o1.A*x1 + o1.B*e;        % tilt
            d2 = o2.C*x2 + o2.D*e; x2 = o2.A*x2 + o2.B*e;        % D^mu
            dfilt = adn*dfilt + (1-adn)*d2;                      % N/(s+N)
            v = g(1)*v1 + g(3)*dfilt;
            vi = o3.C*x3 + o3.D*v; x3 = o3.A*x3 + o3.B*v;        % I^lambda
            u = (1 + g(5))*v + g(6)*vi;
    end
    % plant
    xs = aS*xs + (1-aS)*p.KS*PS(k);  xw = aW*xw + (1-aW)*p.KW*PW(k);  PT = xs + xw;
    xae = aAE*xae + (1-aAE)*p.KAE*(1-p.KN)*PT;
    xfc1 = aFC*xfc1 + (1-aFC)*p.KFC*xae; xfc2 = aFC*xfc2 + (1-aFC)*p.KFC*xae; PFC = xfc1 + xfc2;
    xd = aD*xd + (1-aD)*p.KD*u;       PD = rlim(PD, xd, p.RD*dt);
    xev = aEV*xev + (1-aEV)*p.KEV*u;  PEV = min(max(xev, -p.EVMAX), p.EVMAX);
    xf = aF*xf + (1-aF)*p.KF*df;      PF = rlim(PF, xf, p.RF*dt);
    xb = aB*xb + (1-aB)*p.KB*df;      PB = rlim(PB, xb, p.RB*dt);
    Pnet = p.KN*PT + PFC + PD + PF + PB + PEV - PL(k);
    df = aM*df + (1-aM)*Pnet/p.D;
    ise = ise + df^2*dt; itae = itae + t*abs(df)*dt;
    jdu = jdu + ((u - uprev)/dt)^2*dt; uprev = u;
    if record, out(:,k) = [df; u; PEV; PD; PB+PF; PFC; p.KN*PT]; end
    if ~isfinite(df) || abs(df) > 5
        ise = 1e6; itae = 1e6; jdu = 1e6; return
    end
end
end

function y = rlim(prev, new, lim)
y = prev + min(max(new - prev, -lim), lim);
end
