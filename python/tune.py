import numpy as np, json, sys
from ctrl import CTRL, cost, robust_cost
from scen import scenario
from opt import ALGS
prof = scenario(1)
NFE, RUNS = 4000, int(sys.argv[1]) if len(sys.argv) > 1 else 10
def mk(name):
    return lambda X: np.array([robust_cost(name, x, prof) for x in X])
out = {}
for name in CTRL:
    lb = np.array(CTRL[name][1], float); ub = np.array(CTRL[name][2], float)
    bs = [ALGS['EHBA'](mk(name), lb, ub, n=30, nfe=NFE, seed=s) for s in range(RUNS)]
    b = min(bs, key=lambda B: B.best)
    out[name] = dict(best=float(b.best), x=b.bestx.tolist(), all=[float(B.best) for B in bs])
    print(name, '%.4f' % b.best, np.round(b.bestx, 4), 'mean %.4f' % np.mean(out[name]['all']), flush=True)
json.dump(out, open('res/tuned.json', 'w'), indent=1)
