# EHBA-tuned FOTD–(1+FOPI) controller for EV-integrated islanded microgrid frequency regulation

Code and data for the manuscript "Enhanced honey badger algorithm-tuned cascaded fractional-order tilt-derivative/(1+FOPI) controller for ramp-penalised, multi-condition frequency regulation of an EV-integrated islanded microgrid".

## Contents
- `python/`: reference implementation (NumPy, Numba). Produces every table and figure. Entry points: `tune.py` (Table 3, seeds 0–9), `run_optcmp.py` (Table 4), `run_bench.py` (Table 2), `analyze.py` (Tables 5–8 and figures).
- `matlab/`: MATLAB/Octave implementation of the same model and controllers. Entry points: `run_tuning.m`, `run_optimizer_comparison.m`, `run_benchmarks.m`, `run_scenarios.m`, `run_robustness.m`, `run_simulink.m`, `build_mg_simulink.m`.
- `results/`: saved outputs used in the paper (`tuned.json`, `optcmp_seeds0-9.json`, `bench.json`, `results.json`).
- `simulink/`: `mg_lfc_ehba.slx` (Simulink model; see note below).

## Requirements
- Python 3.10+ with the packages in `requirements.txt`.
- MATLAB R2026b (or Octave for the scripts that avoid toolboxes). Simulink is needed only for `simulink/`.

## Reproducing the results
1. Python: `pip install -r requirements.txt`, then run `python/tune.py 10` for Table 3 and `python/run_optcmp_s0.py` for Table 4 (seeds 0–9, as in the paper).
2. MATLAB: run `run_tuning.m` (RUNS = 10, NFE = 4000, 30 agents) and `run_optimizer_comparison.m`.
3. The MATLAB/Simulink model reproduces the Python cost J for the same gains to within 10⁻¹³ (`validate_against_python.m`).

Random number streams differ between Python and MATLAB, so the two languages produce different optimiser runs. All numbers in the paper come from the Python results in `results/`.

## Notes
- The optimiser results on the tuning problem depend on the random seeds. The paper uses seeds 0–9 for every controller and optimiser comparison.
- The FO-T2F-PID structure is a re-implementation from Prusty et al. (2025).

## Citation
[Add the journal reference and Zenodo DOI here after publication.]

## License
See `LICENSE`.
