%RUN_TUNING Tune all five controllers with EHBA on the robust objective (Scenario 1).
% Manuscript settings: RUNS = 10, NFE = 4000, 30 agents. Each evaluation is three
% 80-s simulations, so a full run is long; reduce RUNS/NFE for a quick test.
if ~exist('RUNS','var'), RUNS = 10; end
if ~exist('NFE','var'),  NFE = 4000; end
D = ctrl_defs(); prof = load_profile(1); G = cell(1,5); stats = zeros(5,3);
for i = 1:5
    f = @(X) evalrows(@(x) mg_robust_cost(D.code(i), x, prof), X);
    best = inf; vals = zeros(RUNS,1);
    for r = 1:RUNS
        rng_set(r); B = opt_ehba(f, D.lb{i}, D.ub{i}, 30, NFE); vals(r) = B.best;
        if B.best < best, best = B.best; G{i} = B.bestx; end
        fprintf('%-11s run %2d/%d  J_rob = %.4f\n', D.names{i}, r, RUNS, B.best);
    end
    stats(i,:) = [best mean(vals) std(vals)];
    fprintf('%-11s best %.4f  [%s]\n', D.names{i}, best, num2str(G{i}, '%.4f '));
end
save('tuned_gains.mat', 'G', 'stats');

