%PLOT_MONTECARLO Figure 10 from results_montecarlo.mat (saved by run_robustness).
load('results_montecarlo.mat'); S = plot_style();
fh = figure('Color','w','Position',[100 100 900 350]);
R = (J(:,1:4) - J(:,5)) ./ J(:,1:4) * 100;
mini_boxplot(R, {'vs PID','vs TID','vs FOPID','vs FO-T2F-PID'}, S.col(1:4));
plot([0.5 4.5], [0 0], 'k-'); ylim([-35 15]); ylabel('Reduction in J by proposed (%)'); box off; grid on
print(fh, '-dpng', '-r200', 'fig_montecarlo.png');
