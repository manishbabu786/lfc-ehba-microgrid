import numpy as np
from model import simulate, frac_op, IDENT, plant_vec, DT

# name: (ctype, lower bounds, upper bounds, param names)
G = 50.0
CTRL = {
 'PID':        (0, [0,0,0], [G,G,10], ['KP','KI','KD']),
 'TID':        (1, [0,1.5,0,0], [G,40,G,10], ['KT','n','KI','KD']),
 'FOPID':      (2, [0,0,0.1,0,0.1], [G,G,0.99,10,0.99], ['KP','KI','lam','KD','mu']),
 'FO-T2F-PID': (3, [0,0,0,0,0,0.1,0.1,0.1], [G,G,G,G,10,0.99,0.99,0.99],
                ['K1','K2','KP','KI','KD','mu1','mu2','lam']),
 'Proposed':   (4, [0,1.5,0,0.1,0,0,0.1], [G,40,10,0.99,G,G,0.99],
                ['KT','n','KD','mu','KP2','KI2','lam']),
}

def ops(name, g):
    c = CTRL[name][0]
    I = IDENT
    if c == 0: return I, I, I
    if c == 1: return frac_op(-1.0 / g[1]), I, I
    if c == 2: return frac_op(-g[2]), frac_op(g[4]), I
    if c == 3: return frac_op(g[5]), frac_op(g[6]), frac_op(-g[7])
    if c == 4: return frac_op(-1.0 / g[1]), frac_op(g[3]), frac_op(-g[6])

def run(name, g, prof, pv=None, record=True):
    g = np.asarray(g, float)
    pv = plant_vec() if pv is None else pv
    (s1, K1), (s2, K2), (s3, K3) = ops(name, g)
    return simulate(CTRL[name][0], g, s1, K1, s2, K2, s3, K3, pv,
                    prof['PL'], prof['PW'], prof['PS'], record)

W_DU = 1e-2
def cost(name, g, prof, pv=None):
    _, ise, itae, jdu = run(name, g, prof, pv, record=False)
    return itae + W_DU * jdu

# robust (multi-condition) design set: nominal, 100 ms delay, M and D -25 %
ROBUST_SET = [plant_vec(), plant_vec(dict(DELAY=0.10)), plant_vec(dict(M=0.3, D=0.0225))]
def robust_cost(name, g, prof):
    return float(np.mean([cost(name, g, prof, pv) for pv in ROBUST_SET]))
