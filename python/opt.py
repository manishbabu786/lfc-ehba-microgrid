"""Optimisers working on a common function-evaluation (NFE) budget.
f(X) takes an (n, d) array and returns n costs."""
import numpy as np
from math import gamma, sin, pi

def _clip(X, lb, ub): return np.clip(X, lb, ub)

class Budget:
    def __init__(self, f, nfe):
        self.f, self.nfe, self.used = f, nfe, 0
        self.best, self.bestx, self.curve = np.inf, None, []
    def __call__(self, X):
        X = np.atleast_2d(X)
        room = self.nfe - self.used
        if room <= 0: return np.full(len(X), np.inf)
        X = X[:room]
        y = np.asarray(self.f(X), float); self.used += len(X)
        i = np.argmin(y)
        if y[i] < self.best: self.best, self.bestx = y[i], X[i].copy()
        self.curve.append((self.used, self.best))
        if len(y) < 0: pass
        return y if len(y) == len(np.atleast_2d(X)) else y
    @property
    def done(self): return self.used >= self.nfe

def _pad(y, n): return y if len(y) == n else np.concatenate([y, np.full(n - len(y), np.inf)])

def pso(f, lb, ub, n=30, nfe=15000, seed=0):
    rng = np.random.default_rng(seed); B = Budget(f, nfe); d = len(lb)
    X = rng.uniform(lb, ub, (n, d)); V = np.zeros((n, d)); vmax = 0.2 * (ub - lb)
    y = _pad(B(X), n); P, py = X.copy(), y.copy(); T = nfe // n; t = 0
    while not B.done:
        w = 0.9 - 0.5 * t / T; g = P[np.argmin(py)]
        V = w * V + 2 * rng.random((n, d)) * (P - X) + 2 * rng.random((n, d)) * (g - X)
        V = np.clip(V, -vmax, vmax); X = _clip(X + V, lb, ub)
        y = _pad(B(X), n); m = y < py; P[m], py[m] = X[m], y[m]; t += 1
    return B

def gwo(f, lb, ub, n=30, nfe=15000, seed=0):
    rng = np.random.default_rng(seed); B = Budget(f, nfe); d = len(lb)
    X = rng.uniform(lb, ub, (n, d)); y = _pad(B(X), n); T = nfe // n; t = 0
    while not B.done:
        o = np.argsort(y); L = X[o[:3]]; a = 2 - 2 * t / T
        Xn = np.zeros_like(X)
        for k in range(3):
            A = 2 * a * rng.random((n, d)) - a; C = 2 * rng.random((n, d))
            Xn += L[k] - A * np.abs(C * L[k] - X)
        X = _clip(Xn / 3, lb, ub); y = _pad(B(X), n); t += 1
    return B

def de(f, lb, ub, n=30, nfe=15000, seed=0, F=0.5, CR=0.9):
    rng = np.random.default_rng(seed); B = Budget(f, nfe); d = len(lb)
    X = rng.uniform(lb, ub, (n, d)); y = _pad(B(X), n)
    while not B.done:
        idx = np.array([rng.choice(np.delete(np.arange(n), i), 3, replace=False) for i in range(n)])
        Vm = X[idx[:, 0]] + F * (X[idx[:, 1]] - X[idx[:, 2]])
        cr = rng.random((n, d)) < CR; cr[np.arange(n), rng.integers(0, d, n)] = True
        U = _clip(np.where(cr, Vm, X), lb, ub); yu = _pad(B(U), n)
        m = yu < y; X[m], y[m] = U[m], yu[m]
    return B

def _hba_move(X, xp, t, T, rng, lb, ub):
    n, d = X.shape; beta, C, eps = 6.0, 2.0, 1e-12
    alpha = C * np.exp(-t / T)
    S = np.sum((X - np.roll(X, -1, 0)) ** 2, 1)
    di = xp - X; dist2 = np.sum(di ** 2, 1)
    I = rng.random(n) * S / (4 * pi * dist2 + eps)
    Fl = np.where(rng.random(n) <= 0.5, 1.0, -1.0)[:, None]
    r = rng.random(n)[:, None]
    r3, r4, r5, r7 = (rng.random((n, 1)) for _ in range(4))
    dig = xp + Fl * beta * I[:, None] * xp + Fl * r3 * alpha * di * np.abs(np.cos(2 * pi * r4) * (1 - np.cos(2 * pi * r5)))
    hon = xp + Fl * r7 * alpha * di
    return _clip(np.where(r < 0.5, dig, hon), lb, ub)

def hba(f, lb, ub, n=30, nfe=15000, seed=0):
    rng = np.random.default_rng(seed); B = Budget(f, nfe)
    X = rng.uniform(lb, ub, (n, len(lb))); y = _pad(B(X), n); T = nfe // n; t = 0
    while not B.done:
        xp = X[np.argmin(y)].copy(); Xn = _hba_move(X, xp, t, T, rng, lb, ub)
        yn = _pad(B(Xn), n); m = yn < y; X[m], y[m] = Xn[m], yn[m]; t += 1
    return B

def _levy(rng, size, b=1.5):
    s = (gamma(1 + b) * sin(pi * b / 2) / (gamma((1 + b) / 2) * b * 2 ** ((b - 1) / 2))) ** (1 / b)
    return rng.standard_normal(size) * s / np.abs(rng.standard_normal(size)) ** (1 / b)

def ehba(f, lb, ub, n=30, nfe=15000, seed=0, jr=0.25):
    """Enhanced HBA: (i) tent-chaotic + opposition-based initialisation,
    (ii) HBA digging/honey moves with greedy selection, (iii) quasi-opposition
    generation jumping on the current population bounds, (iv) Levy-flight elite
    refinement with a shrinking step. All extra evaluations count toward NFE."""
    rng = np.random.default_rng(seed); B = Budget(f, nfe); d = len(lb)
    z = rng.random((n, d))
    for _ in range(10): z = np.where(z < 0.7, z / 0.7, (1 - z) / 0.3)   # tent map
    z = np.clip(z, 1e-6, 1 - 1e-6)
    X0 = lb + z * (ub - lb); Xo = lb + ub - X0
    A = np.vstack([X0, Xo]); ya = _pad(B(A), 2 * n); o = np.argsort(ya)[:n]
    X, y = A[o].copy(), ya[o].copy()
    T = max(1, int(nfe / (n * (1 + jr) + 1))); t = 0
    while not B.done:
        ib = np.argmin(y); xp = X[ib].copy()
        Xn = _hba_move(X, xp, t, T, rng, lb, ub)
        yn = _pad(B(Xn), n); m = yn < y; X[m], y[m] = Xn[m], yn[m]
        if B.done: break
        if rng.random() < jr:   # quasi-opposition jumping with dynamic bounds
            lo, hi = X.min(0), X.max(0); c = (lo + hi) / 2; xo = lo + hi - X
            Q = _clip(c + (xo - c) * rng.random((n, d)), lb, ub)
            yq = _pad(B(Q), n); m = yq < y; X[m], y[m] = Q[m], yq[m]
            if B.done: break
        ib = np.argmin(y); step = 0.05 * (1 - t / T) ** 2 + 1e-4
        xl = _clip(X[ib] + step * _levy(rng, d) * (ub - lb), lb, ub)
        yl = _pad(B(xl[None]), 1)[0]
        if yl < y[ib]: X[ib], y[ib] = xl, yl
        else:   # replace worst with Levy-perturbed elite to keep diversity
            iw = np.argmax(y); xw = _clip(X[ib] + 10 * step * _levy(rng, d) * (ub - lb), lb, ub)
            yw = _pad(B(xw[None]), 1)[0]
            if yw < y[iw]: X[iw], y[iw] = xw, yw
        t += 1
    return B

ALGS = {'EHBA': ehba, 'HBA': hba, 'GWO': gwo, 'PSO': pso, 'DE': de}
