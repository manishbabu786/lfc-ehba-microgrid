import numpy as np, json
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from scipy.stats import ranksums, wilcoxon
from ctrl import run, cost, CTRL, W_DU
from scen import scenario, scenario4, t
from model import plant_vec

plt.rcParams.update({'font.family': 'DejaVu Sans', 'font.size': 9, 'axes.spines.top': False,
    'axes.spines.right': False, 'axes.grid': True, 'grid.color': '#e6e6e6', 'grid.linewidth': 0.6,
    'axes.edgecolor': '#888888', 'axes.labelcolor': '#191919', 'xtick.color': '#666666',
    'ytick.color': '#666666', 'legend.frameon': False, 'figure.dpi': 200})
NAMES = ['PID', 'TID', 'FOPID', 'FO-T2F-PID', 'Proposed']
LBL = {'PID': 'EHBA: PID', 'TID': 'EHBA: TID', 'FOPID': 'EHBA: FOPID',
       'FO-T2F-PID': 'EHBA: FO-T2F-PID', 'Proposed': 'EHBA: FOTD-(1+FOPI) (proposed)'}
COL = {'Proposed': '#257de0', 'PID': '#f47230', 'TID': '#00b894', 'FOPID': '#f2a600', 'FO-T2F-PID': '#ee7fac'}
LS = {'Proposed': '-', 'PID': '--', 'TID': '-.', 'FOPID': ':', 'FO-T2F-PID': (0, (5, 1, 1, 1))}
LW = {n: 1.2 for n in NAMES}; LW['Proposed'] = 1.8
tuned = json.load(open('res/tuned.json'))
G = {n: tuned[n]['x'] for n in NAMES}
R = {}

def settle(df, t0, t1, band=0.002):
    m = (t >= t0) & (t < t1); idx = np.where(np.abs(df[m]) > band)[0]
    return float(t[m][idx[-1]] - t0) if len(idx) else 0.0

def metrics(n, prof, pv=None):
    o, ise, itae, jdu = run(n, G[n], prof, pv)
    df = o[0]
    return dict(J=itae + W_DU * jdu, ISE=ise, ITAE=itae, IAE=float(np.sum(np.abs(df)) * 0.01),
                OS=float(df.max()), US=float(df.min()), EVramp=float(np.sqrt(jdu / t[-1])),
                ts20=settle(df, 20, 40), ts5=settle(df, 5, 20), ts40=settle(df, 40, 60), ts60=settle(df, 60, 80)), o

# ---- scenarios 1-3 ----
OUT = {}
for k in [1, 2, 3]:
    p = scenario(k); OUT[k] = {}
    fig = plt.figure(figsize=(7.2, 4.4)); gs = fig.add_gridspec(2, 2, height_ratios=[1.1, 1])
    ax = fig.add_subplot(gs[0, :]); zz = [fig.add_subplot(gs[1, 0]), fig.add_subplot(gs[1, 1])]
    for n in NAMES:
        m, o = metrics(n, p); OUT[k][n] = m
        kw = dict(ls=LS[n], color=COL[n], lw=LW[n], zorder=3 if n == 'Proposed' else 2)
        ax.plot(t, o[0], label=LBL[n], **kw)
        for z in zz: z.plot(t, o[0], **kw)
    ax.set_ylabel('Δf (pu)'); ax.set_xlim(0, 80)
    ax.legend(ncol=3, fontsize=7, loc='lower center', bbox_to_anchor=(0.5, 1.0))
    for z, (a, b) in zip(zz, [(19.8, 23.5), (39.8, 43.5)]):
        z.set_xlim(a, b); z.set_xlabel('Time (s)'); z.set_title(f'detail {a}–{b} s', fontsize=8)
    zz[0].set_ylabel('Δf (pu)'); ax.set_xlabel('Time (s)')
    fig.tight_layout(); fig.savefig(f'fig/fig_s{k}_df.png'); plt.close(fig)
R['scen'] = OUT

# ---- disturbance profiles ----
fig, axs = plt.subplots(3, 1, figsize=(7.2, 4.6), sharex=True)
p = scenario(3)
for ax, key, lab in zip(axs, ['PL', 'PW', 'PS'], ['ΔP_L (pu)', 'ΔP_W input (pu)', 'ΔP_S input (pu)']):
    ax.plot(t, p[key], color='#257de0', lw=1.0); ax.set_ylabel(lab)
axs[0].plot(t, scenario(1)['PL'], color='#191919', lw=1.2, ls='--', label='deterministic part (S1)')
axs[0].legend(fontsize=7); axs[-1].set_xlabel('Time (s)')
fig.tight_layout(); fig.savefig('fig/fig_profiles.png'); plt.close(fig)

# ---- power sharing, proposed, S3 ----
o = run('Proposed', G['Proposed'], scenario(3))[0]
fig, ax = plt.subplots(figsize=(7.2, 2.8))
for i, lab, c in [(2, 'EV aggregator P_EV', '#257de0'), (6, 'RES to bus K_n(P_W+P_S)', '#f47230'),
                  (4, 'BESS+FESS', '#00b894'), (3, 'DEG P_D', '#6a4ce2'), (5, 'Fuel cell P_FC', '#ec4647')]:
    ax.plot(t, o[i], color=c, lw=1.2, label=lab)
ax.plot(t, scenario(3)['PL'], color='#191919', lw=0.8, ls='--', label='load ΔP_L')
ax.set_xlabel('Time (s)'); ax.set_ylabel('Power deviation (pu)'); ax.legend(ncol=3, fontsize=7)
fig.tight_layout(); fig.savefig('fig/fig_power_sharing.png'); plt.close(fig)
R['share'] = dict(ev_peak=float(np.abs(o[2]).max()), deg_peak=float(np.abs(o[3]).max()),
                  ess_peak=float(np.abs(o[4]).max()), fc_peak=float(np.abs(o[5]).max()))

# ---- sensitivity (scenario 4, rapid random load) ----
p4 = scenario4()
cases = [('Nominal', {})]
for f in [-50, -25, 25, 50]: cases.append((f'M, D {f:+d}%', dict(M=0.4 * (1 + f / 100), D=0.03 * (1 + f / 100))))
for f in [-50, 50]: cases.append((f'T_EV {f:+d}%', dict(TEV=1 + f / 100)))
for f in [-25, 25]: cases.append((f'K_EV {f:+d}%', dict(KEV=1 + f / 100)))
for f in [-50, 50]: cases.append((f'T_D, K_D {f:+d}%', dict(TD=2 * (1 + f / 100), KD=0.003 * (1 + f / 100))))
for d in [0.1, 0.15]: cases.append((f'delay {int(d*1000)} ms', dict(DELAY=d)))
SENS = {}
for lab, ov in cases:
    pv = plant_vec(ov); SENS[lab] = {n: metrics(n, p4, pv)[0] for n in NAMES}
R['sens'] = SENS
fig, axs = plt.subplots(1, 2, figsize=(7.2, 2.8), sharey=True)
for ax, fs in zip(axs, [25, 50]):
    for f, c, ls in [(0, '#191919', '-'), (-fs, '#257de0', '--'), (fs, '#f47230', ':')]:
        pv = plant_vec(dict(M=0.4 * (1 + f / 100), D=0.03 * (1 + f / 100)))
        ax.plot(t, run('Proposed', G['Proposed'], p4, pv)[0][0], color=c, ls=ls, lw=1.2,
                label='nominal' if f == 0 else f'M, D {f:+d}%')
    ax.set_xlabel('Time (s)'); ax.legend(fontsize=7); ax.set_xlim(0, 80)
axs[0].set_ylabel('Δf (pu)'); fig.tight_layout(); fig.savefig('fig/fig_sensitivity.png'); plt.close(fig)
fig, ax = plt.subplots(figsize=(7.2, 1.8)); ax.plot(t, p4['PL'], color='#257de0', lw=1.1)
ax.set_xlabel('Time (s)'); ax.set_ylabel('ΔP_L (pu)'); fig.tight_layout(); fig.savefig('fig/fig_s4_load.png'); plt.close(fig)

# ---- delay margin ----
p1 = scenario(1); DM = {}
for n in NAMES:
    dm = None
    for d in np.arange(0.05, 1.001, 0.01):
        o = run(n, G[n], p1, plant_vec(dict(DELAY=round(d, 2))))[0][0]
        if not np.all(np.isfinite(o)) or np.max(np.abs(o[t >= 70])) > 0.02 or np.max(np.abs(o)) > 1:
            dm = round(d - 0.01, 2); break
    DM[n] = dm if dm is not None else '>1.0'
R['delay_margin'] = DM

# ---- Monte Carlo ----
rng = np.random.default_rng(2026); MC = {n: [] for n in NAMES}; DLY = []
for i in range(200):
    ov = dict(M=0.4 * rng.uniform(0.7, 1.3), D=0.03 * rng.uniform(0.7, 1.3), TEV=rng.uniform(0.7, 1.3),
              KEV=rng.uniform(0.7, 1.3), DELAY=round(rng.uniform(0.03, 0.12), 2))
    DLY.append(ov['DELAY']); pv = plant_vec(ov); prof = scenario(3, seed=1000 + i)
    for n in NAMES:
        _, ise, itae, jdu = run(n, G[n], prof, pv, record=False); MC[n].append([itae + W_DU * jdu, itae, ise])
MC = {n: np.array(v) for n, v in MC.items()}
win = np.argmin(np.stack([MC[n][:, 0] for n in NAMES]), 0)
R['mc'] = {n: dict(J_mean=float(MC[n][:, 0].mean()), J_std=float(MC[n][:, 0].std()),
                   J_p95=float(np.percentile(MC[n][:, 0], 95)), J_med=float(np.median(MC[n][:, 0])), ITAE_med=float(np.median(MC[n][:, 1])), J_max=float(MC[n][:, 0].max()), paired_p=(float(wilcoxon(MC['Proposed'][:, 0], MC[n][:, 0]).pvalue) if n != 'Proposed' else None), med_impr=float(np.median((MC[n][:, 0]-MC['Proposed'][:, 0])/MC[n][:, 0]*100)), ITAE_mean=float(MC[n][:, 1].mean()),
                   ISE_mean=float(MC[n][:, 2].mean()), unstable=int(np.sum(MC[n][:, 0] > 1e5)),
                   wins=int(np.sum(win == i)),
                   p_vs_prop=(float(ranksums(MC['Proposed'][:, 0], MC[n][:, 0]).pvalue) if n != 'Proposed' else None))
           for i, n in enumerate(NAMES)}
fig, ax = plt.subplots(figsize=(7.2, 2.8)); RIV = [n for n in NAMES if n != 'Proposed']
imp = [(MC[n][:, 0] - MC['Proposed'][:, 0]) / MC[n][:, 0] * 100 for n in RIV]
bp = ax.boxplot(imp, patch_artist=True, widths=0.5, medianprops=dict(color='#191919'), flierprops=dict(markersize=3))
for b, n in zip(bp['boxes'], RIV): b.set_facecolor(COL[n]); b.set_alpha(0.75); b.set_edgecolor('#191919')
ax.axhline(0, color='#191919', lw=0.8); ax.set_xticks(range(1, 5)); ax.set_xticklabels(['vs ' + n for n in RIV])
ax.set_ylabel('Reduction in J by proposed (%)'); ax.set_ylim(-35, 15)
fig.tight_layout(); fig.savefig('fig/fig_montecarlo.png'); plt.close(fig)

DLY = np.array(DLY); R['mc_pair'] = {}
for n in NAMES[:-1]:
    better = MC['Proposed'][:, 0] < MC[n][:, 0]
    R['mc_pair'][n] = dict(frac_better=float(better.mean()), delay_when_better=float(DLY[better].mean()),
        delay_when_worse=float(DLY[~better].mean()) if (~better).any() else None,
        frac_better_delay_le_80ms=float(better[DLY <= 0.08].mean()), frac_better_delay_gt_80ms=float(better[DLY > 0.08].mean()))
R['mc_delay_n'] = dict(le80=int((DLY <= 0.08).sum()), gt80=int((DLY > 0.08).sum()))
# ---- optimiser comparison ----
oc = json.load(open('res/optcmp.json')); R['optcmp'] = {}
ALG = ['EHBA', 'HBA', 'GWO', 'PSO', 'DE']; AC = dict(zip(ALG, ['#257de0', '#f47230', '#00b894', '#f2a600', '#ee7fac']))
fig, ax = plt.subplots(figsize=(7.2, 2.8)); grid = np.arange(100, 4001, 50)
for a in ALG:
    v = np.array(oc[a]['best'])
    R['optcmp'][a] = dict(mean=float(v.mean()), std=float(v.std()), best=float(v.min()), worst=float(v.max()),
                          p=(float(ranksums(oc['EHBA']['best'], v).pvalue) if a != 'EHBA' else None))
    curves = []
    for c in oc[a]['curves']:
        c = np.array(c); idx = np.searchsorted(c[:, 0], grid, side='right') - 1
        curves.append(np.where(idx >= 0, c[np.clip(idx, 0, None), 1], np.nan))
    ax.plot(grid, np.nanmean(curves, 0), color=AC[a], lw=1.8 if a == 'EHBA' else 1.2, label=a,
            ls='-' if a == 'EHBA' else '--')
ax.set_yscale('log'); ax.set_xlabel('Function evaluations'); ax.set_ylabel('Mean best J_rob (15 runs)'); ax.legend(ncol=5, fontsize=7)
ax.set_xlim(60, 4000); fig.tight_layout(); fig.savefig('fig/fig_convergence.png'); plt.close(fig)

# ---- benchmark table ----
bj = json.load(open('res/bench.json')); R['bench'] = {}
for fn, d in bj.items():
    R['bench'][fn] = {a: dict(mean=float(np.mean(v)), std=float(np.std(v)),
                      p=(float(ranksums(d['EHBA'], v).pvalue) if a != 'EHBA' else None),
                      better=(None if a == 'EHBA' else ('=' if ranksums(d['EHBA'], v).pvalue >= 0.05 else ('+' if np.median(d['EHBA']) < np.median(v) else '-'))))
                      for a, v in d.items()}
R['gains'] = {n: dict(zip(CTRL[n][3], tuned[n]['x'])) for n in NAMES}
R['tune_stats'] = {n: dict(best=tuned[n]['best'], mean=float(np.mean(tuned[n]['all'])), std=float(np.std(tuned[n]['all']))) for n in NAMES}
json.dump(R, open('res/results.json', 'w'), indent=1)
print('done')
