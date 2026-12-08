EHBA-tuned FOTD-(1+FOPI) microgrid LFC study - MATLAB / Octave version
=========================================================================

Requirements: MATLAB R2016b or newer (no toolboxes needed), or GNU Octave 6+.
Put all files in one folder and make it the current folder.

Quick start (reproduces the manuscript's tables/figures with the reported gains)
  validate_against_python   % re-simulates 5 controllers x 3 scenarios, compares with Python (Tables 5-6)
  run_scenarios             % Figs 3, 5-8 and results_scenarios.txt
  run_robustness            % Table 7, delay margin, Monte Carlo (Table 8), Figs 9-10
                            % (DO_MC = false; run_robustness  -> skips the 1000-simulation Monte Carlo)
  plot_montecarlo           % redraws Fig 10 from results_montecarlo.mat

Simulink model (needs Simulink; no other toolboxes)
  build_mg_simulink         % creates mg_lfc_ehba.slx (run once)
  run_simulink              % simulates all 5 controllers, compares with the script model
  Interactive use: sim_setup(ctrl, scen) then open mg_lfc_ehba and press Run.
    ctrl: 1 PID, 2 TID, 3 FOPID, 4 FO-T2F-PID, 5 proposed;  scen: 1-4.
    Opening the model and pressing Run with nothing set up uses ctrl 5, scenario 3.
  The model is fixed-step discrete (Ts = 10 ms) with exact ZOH blocks, so it gives
  the same numbers as mg_simulate.m and the manuscript. Plant parameters live in
  the struct 'mg', controller gains and fractional-operator matrices in 'c'.

Re-tuning from scratch (long: each evaluation = three 80-s simulations)
  RUNS = 10; NFE = 4000; run_tuning              % writes tuned_gains.mat (Table 3)
  RUNS = 15; NFE = 4000; run_optimizer_comparison % Table 4, Fig 4
  RUNS = 30; run_benchmarks                       % Table 2 (F1-F13)
  Once tuned_gains.mat exists, run_scenarios / run_robustness use it automatically
  instead of the manuscript gains. Tip: use parfor over runs to speed up tuning.

Files
  mg_params.m          plant parameters (Table 1); override e.g. mg_params('DELAY',0.1)
  mg_simulate.m        discrete-time (10 ms) microgrid + controller simulation
  frac_op.m            Oustaloup s^alpha, [1e-3, 1e2] rad/s, N = 5, exact ZOH state space
  it2flc.m             interval type-2 fuzzy block of the FO-T2F-PID benchmark
  ctrl_defs.m          controller structures and search bounds
  mg_cost.m            J = ITAE + 1e-2 * int (du/dt)^2 dt
  mg_robust_cost.m     mean J over nominal, 100 ms delay, M and D -25 %
  opt_ehba.m           enhanced honey badger algorithm; opt_hba/gwo/pso/de.m rivals
  bench_funcs.m        benchmark functions F1-F13
  profiles.mat         exact Scenario 1-4 disturbance profiles used in the paper
  mc_params.csv        the 200 Monte Carlo parameter draws used in the paper
  make_scenario.m      regenerates scenarios with MATLAB's RNG (used for Monte Carlo noise)

Notes
  * Scenarios 1-4 load profiles.mat, so MATLAB results match the paper to ~1e-13.
  * Monte Carlo uses the paper's 200 parameter draws but MATLAB-generated noise,
    so its numbers differ slightly from Table 8 (same conclusions).
  * Optimiser runs use MATLAB's RNG, so individual runs differ from the paper;
    statistics (mean/SD over runs) should be similar.
