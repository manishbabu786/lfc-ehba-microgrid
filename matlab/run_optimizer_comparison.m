%RUN_OPTIMIZER_COMPARISON EHBA vs HBA, GWO, PSO, DE tuning the proposed controller
% (Table 4, Figure 4). Manuscript: RUNS = 15, NFE = 4000.
if ~exist('RUNS','var'), RUNS = 15; end
if ~exist('NFE','var'),  NFE = 4000; end
D = ctrl_defs(); prof = load_profile(1); i = 5;
f = @(X) evalrows(@(x) mg_robust_cost(4, x, prof), X);
alg = {@opt_ehba, @opt_hba, @opt_gwo, @opt_pso, @opt_de}; an = {'EHBA','HBA','GWO','PSO','DE'};
best = zeros(RUNS, 5); curves = cell(RUNS, 5);
for a = 1:5
    for r = 1:RUNS
        rng_set(100 + r); B = alg{a}(f, D.lb{i}, D.ub{i}, 30, NFE);
        best(r,a) = B.best; curves{r,a} = B.curve;
    end
    fprintf('%-5s mean %.4f  std %.4f  best %.4f  worst %.4f\n', an{a}, mean(best(:,a)), std(best(:,a),1), min(best(:,a)), max(best(:,a)));
end
save('results_optcmp.mat', 'best', 'curves', 'an');
figure('Color','w'); hold on; grid = 100:50:NFE; S = plot_style(); cc = S.col([5 1 2 3 4]);
for a = 1:5
    M = zeros(RUNS, numel(grid));
    for r = 1:RUNS
        c = curves{r,a};
        for g = 1:numel(grid), k = find(c(:,1) <= grid(g), 1, 'last'); if isempty(k), M(r,g) = NaN; else, M(r,g) = c(k,2); end, end
    end
    semilogy(grid, mean(M,1), 'Color', cc{a}, 'LineWidth', 1.2 + 0.6*(a==1));
end
set(gca, 'YScale', 'log'); xlabel('Function evaluations'); ylabel('Mean best J_{rob}'); legend(an); box off
print('-dpng', '-r200', 'fig_convergence.png');
