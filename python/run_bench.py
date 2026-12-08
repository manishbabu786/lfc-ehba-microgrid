import numpy as np, json
from scipy.stats import ranksums
from opt import ALGS; from bench import FUNCS
R = 30; res = {}
for fn, (f, b) in FUNCS.items():
    lb = -b * np.ones(30); ub = b * np.ones(30); res[fn] = {}
    for a, A in ALGS.items():
        res[fn][a] = [float(A(f, lb, ub, seed=s).best) for s in range(R)]
    print(fn, {a: '%.2e' % np.mean(v) for a, v in res[fn].items()}, flush=True)
json.dump(res, open('res/bench.json', 'w'))
