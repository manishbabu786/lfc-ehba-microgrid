"""Benchmark isolated microgrid (PV, wind, AE-FC, DEG, BESS, FESS, EV aggregator)
LFC simulation in discrete time (ZOH, dt = 0.01 s), numba-accelerated.
Fractional operators: Oustaloup recursive approximation realised as a cascade of
first-order sections, each discretised exactly (ZOH)."""
import numpy as np
from numba import njit

DT = 0.001
# nominal plant parameters (Pan & Das 2015 benchmark, as tabulated in Prusty et al.)
PLANT = dict(KS=1.0, TS=1.8, KW=1.0, TW=1.5, KAE=0.002, TAE=0.5, KFC=0.01, TFC=4.0,
             KF=-0.01, TF=0.1, KB=-0.003, TB=0.1, KD=0.003, TD=2.0, KEV=1.0, TEV=1.0,
             M=0.4, D=0.03, KN=0.6, RD=0.01, RF=0.9, RB=0.2, EVMAX=0.5, DELAY=0.05)
PKEYS = list(PLANT.keys())

def plant_vec(over=None):
    p = dict(PLANT)
    if over: p.update(over)
    return np.array([p[k] for k in PKEYS], dtype=np.float64)

WB, WH, NOUS = 1e-3, 1e2, 5
def oustaloup(alpha, wb=WB, wh=WH, N=NOUS):
    """s^alpha ~ K prod (s+z_k)/(s+p_k), alpha in (-1,1)."""
    k = np.arange(-N, N + 1)
    r = wh / wb
    z = wb * r ** ((k + N + 0.5 - alpha / 2) / (2 * N + 1))
    p = wb * r ** ((k + N + 0.5 + alpha / 2) / (2 * N + 1))
    return z, p, wh ** alpha

def frac_op(alpha):
    z, p, K = oustaloup(alpha)
    a = np.exp(-p * DT)
    b = (1 - a) / p
    return np.vstack([z - p, a, b]), K   # rows: (z-p), a, b

IDENT = (np.vstack([np.zeros(1), np.ones(1), np.zeros(1)]), 1.0)  # passthrough

@njit(cache=True)
def fop_step(sec, K, st, u):
    y = u
    for i in range(sec.shape[1]):
        out = y + sec[0, i] * st[i]
        st[i] = sec[1, i] * st[i] + sec[2, i] * y
        y = out
    return K * y

@njit(cache=True)
def lag(x, u, K, T):
    a = np.exp(-DT / T)
    return a * x + (1 - a) * K * u

@njit(cache=True)
def rate(prev, new, R):
    d = new - prev
    lim = R * DT
    if d > lim: d = lim
    elif d < -lim: d = -lim
    return prev + d

# ---------- interval type-2 fuzzy (base-paper structure) ----------
CENT = np.array([-1.0, -0.5, 0.0, 0.5, 1.0])
RULE = np.array([[0, 0, 1, 1, 2], [0, 1, 1, 2, 3], [1, 1, 2, 3, 3],
                 [1, 2, 3, 3, 4], [2, 3, 3, 4, 4]])
@njit(cache=True)
def tri(x, c, w, i):
    if i == 0 and x <= c: return 1.0
    if i == 4 and x >= c: return 1.0
    v = 1.0 - abs(x - c) / w
    return v if v > 0 else 0.0

@njit(cache=True)
def it2flc(e, de, cent, rule):
    if e > 1: e = 1.0
    if e < -1: e = -1.0
    if de > 1: de = 1.0
    if de < -1: de = -1.0
    nu = 0.0; du = 0.0; nl = 0.0; dl = 0.0
    for i in range(5):
        ue = tri(e, cent[i], 0.65, i); le = tri(e, cent[i], 0.35, i)
        if ue == 0.0: continue
        for j in range(5):
            ud = tri(de, cent[j], 0.65, j)
            if ud == 0.0: continue
            ld = tri(de, cent[j], 0.35, j)
            fu = min(ue, ud); fl = min(le, ld)
            y = cent[rule[i, j]]
            nu += fu * y; du += fu; nl += fl * y; dl += fl
    yu = nu / du if du > 0 else 0.0
    yl = nl / dl if dl > 0 else yu
    return 0.5 * (yu + yl)

NDER = 100.0
@njit(cache=True)
def simulate(ctype, g, s1, K1, s2, K2, s3, K3, pv, PL, PWin, PSin, record):
    """ctype: 0 PID,1 TID,2 FOPID,3 FO-T2F-PID,4 proposed FOTD-(1+FOPI)."""
    n = PL.shape[0]
    KS,TS,KW,TW,KAE,TAE,KFC,TFC,KF,TF,KB,TB,KD,TD,KEV,TEV,M,D,KN,RD,RF,RB,EVMAX,DELAY = pv
    nd = int(round(DELAY / DT))
    buf = np.zeros(nd + 1)
    xs = 0.0; xw = 0.0; xae = 0.0; xfc1 = 0.0; xfc2 = 0.0
    xf = 0.0; xb = 0.0; xd = 0.0; xev = 0.0; df = 0.0
    PF = 0.0; PB = 0.0; PD = 0.0; PEV = 0.0
    st1 = np.zeros(s1.shape[1]); st2 = np.zeros(s2.shape[1]); st3 = np.zeros(s3.shape[1])
    integ = 0.0; integ2 = 0.0; dfilt = 0.0; dfilt2 = 0.0
    eprev = 0.0; uprev = 0.0
    adn = np.exp(-NDER * DT)
    out = np.zeros((7, n)) if record else np.zeros((7, 1))
    J_ise = 0.0; J_itae = 0.0; J_du = 0.0
    for k in range(n):
        t = k * DT
        # measurement with communication delay
        for i in range(nd):
            buf[i] = buf[i + 1]
        buf[nd] = df
        e = -buf[0]
        # ---------- controller ----------
        if ctype == 0:       # PID with filtered derivative
            integ += e * DT
            dfilt = adn * dfilt + (1 - adn) * e
            der = NDER * (e - dfilt)
            u = g[0] * e + g[1] * integ + g[2] * der
        elif ctype == 1:     # TID: Kt s^(-1/n) + Ki/s + Kd s
            integ += e * DT
            dfilt = adn * dfilt + (1 - adn) * e
            der = NDER * (e - dfilt)
            u = g[0] * fop_step(s1, K1, st1, e) + g[2] * integ + g[3] * der
        elif ctype == 2:     # FOPID: Kp + Ki s^-lam + Kd s^mu
            u = g[0] * e + g[1] * fop_step(s1, K1, st1, e) + g[3] * fop_step(s2, K2, st2, e)
        elif ctype == 3:     # FO-T2F-PID (Prusty et al. structure)
            de = fop_step(s1, K1, st1, e)          # D^mu1 e
            y = it2flc(g[0] * e, g[1] * de, CENT, RULE)
            u = g[2] * y + g[3] * fop_step(s3, K3, st3, y) + g[4] * fop_step(s2, K2, st2, y)
        else:                # proposed: (1 + Kp2 + Ki2 s^-lam) * (Kt s^(-1/n) + Kd s^mu N/(s+N)) e
            v1 = fop_step(s1, K1, st1, e)            # tilt
            d2 = fop_step(s2, K2, st2, e)            # D^mu
            dfilt = adn * dfilt + (1 - adn) * d2     # derivative filter N/(s+N)
            v = g[0] * v1 + g[2] * dfilt
            u = (1.0 + g[4]) * v + g[5] * fop_step(s3, K3, st3, v)
        # ---------- plant ----------
        xs = lag(xs, PSin[k], KS, TS)
        xw = lag(xw, PWin[k], KW, TW)
        PT = xs + xw
        xae = lag(xae, (1 - KN) * PT, KAE, TAE)
        xfc1 = lag(xfc1, xae, KFC, TFC); xfc2 = lag(xfc2, xae, KFC, TFC)
        PFC = xfc1 + xfc2
        xd = lag(xd, u, KD, TD); PD = rate(PD, xd, RD)
        xev = lag(xev, u, KEV, TEV)
        PEV = xev
        if PEV > EVMAX: PEV = EVMAX
        elif PEV < -EVMAX: PEV = -EVMAX
        xf = lag(xf, df, KF, TF); PF = rate(PF, xf, RF)
        xb = lag(xb, df, KB, TB); PB = rate(PB, xb, RB)
        Pnet = KN * PT + PFC + PD + PF + PB + PEV - PL[k]
        a = np.exp(-D * DT / M)
        df = a * df + (1 - a) * Pnet / D
        J_ise += df * df * DT
        J_itae += t * abs(df) * DT
        J_du += ((u - uprev) / DT) ** 2 * DT
        uprev = u
        if record:
            out[0, k] = df; out[1, k] = u; out[2, k] = PEV; out[3, k] = PD
            out[4, k] = PB + PF; out[5, k] = PFC; out[6, k] = KN * PT
        if not np.isfinite(df) or abs(df) > 5:
            return out, 1e6, 1e6, 1e6
    return out, J_ise, J_itae, J_du
