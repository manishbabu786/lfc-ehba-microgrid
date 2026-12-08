import numpy as np
from model import DT
T_END = 80.0
t = np.arange(0, T_END, DT)

def ou(seed, sigma, tau):
    rng = np.random.default_rng(seed)
    x = np.zeros_like(t); a = np.exp(-DT / tau)
    w = rng.standard_normal(t.size) * sigma * np.sqrt(1 - a * a)
    for k in range(1, t.size): x[k] = a * x[k - 1] + w[k]
    return x

def steps(levels):
    y = np.zeros_like(t)
    for (t0, v) in levels: y[t >= t0] = v
    return y

def ramp(points):
    tt, vv = zip(*points); return np.interp(t, tt, vv)

def scenario(k, seed=1):
    PL = steps([(5, 0.10), (20, 0.25), (40, 0.05), (60, 0.15)])  # load deviation (pu)
    PW = np.zeros_like(t); PS = np.zeros_like(t)
    if k >= 2:   # wind: gust drop + turbulence
        PW = steps([(30, -0.08), (50, -0.03)]) + ou(seed, 0.03, 2.0)
    if k >= 3:   # solar: cloud passage + flicker; load noise
        PS = ramp([(0, 0), (45, 0), (50, -0.12), (65, -0.12), (70, 0.0), (80, 0)]) + ou(seed + 100, 0.01, 0.5)
        PL = PL + ou(seed + 200, 0.01, 1.0)
    return dict(PL=PL, PW=PW, PS=PS)

def scenario4(seed=7):
    """rapid random step load (robustness study)"""
    rng = np.random.default_rng(seed)
    lv = []; tk = 2.0
    while tk < T_END:
        lv.append((tk, rng.uniform(-0.2, 0.3))); tk += rng.uniform(4, 9)
    return dict(PL=steps(lv), PW=np.zeros_like(t), PS=np.zeros_like(t))
