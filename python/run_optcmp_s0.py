import numpy as np, json
from ctrl import CTRL, cost, robust_cost
from scen import scenario
from opt import ALGS
prof = scenario(1); name = 'Proposed'
lb = np.array(CTRL[name][1], float); ub = np.array(CTRL[name][2], float)
f = lambda X: np.array([robust_cost(name, x, prof) for x in X])
out = {}
for a, A in ALGS.items():
    bs = [A(f, lb, ub, n=30, nfe=4000, seed=s) for s in range(10)]
    out[a] = dict(best=[float(B.best) for B in bs], x=[B.bestx.tolist() for B in bs],
                  curves=[[list(map(float, c)) for c in B.curve] for B in bs])
    v = out[a]['best']; print(a, 'mean %.4f std %.4f min %.4f max %.4f' % (np.mean(v), np.std(v), min(v), max(v)), flush=True)
json.dump(out, open('res/optcmp_seeds0-9.json', 'w'))
