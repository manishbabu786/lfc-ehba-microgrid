%RUN_BENCHMARKS EHBA vs HBA, GWO, PSO, DE on F1-F13 (D = 30, 30 agents, 15000 NFE).
% Set RUNS = 30 to reproduce Table 2 (statistically; RNG streams differ from Python).
if ~exist('RUNS','var'), RUNS = 30; end
[F, bnd] = bench_funcs(); D = 30; n = 30; nfe = 15000;
alg = {@opt_ehba, @opt_hba, @opt_gwo, @opt_pso, @opt_de}; an = {'EHBA','HBA','GWO','PSO','DE'};
res = zeros(numel(F), numel(alg), RUNS);
for fi = 1:numel(F)
    lb = -bnd(fi)*ones(1,D); ub = bnd(fi)*ones(1,D);
    for a = 1:numel(alg)
        for r = 1:RUNS
            rng_set(r);
            B = alg{a}(F{fi}, lb, ub, n, nfe); res(fi,a,r) = B.best;
        end
    end
    mu = mean(res(fi,:,:),3); fprintf('F%-2d', fi);
    for a = 1:numel(alg), fprintf('  %s %.2e', an{a}, mu(a)); end
    fprintf('\n');
end
save('results_benchmarks.mat', 'res', 'an');
