%RUN_ROBUSTNESS Sensitivity (Table 7, Fig 9), delay margin and Monte Carlo (Table 8, Fig 10).
% Set DO_MC = false to skip the 200-case Monte Carlo (1000 simulations).
if ~exist('DO_MC','var'), DO_MC = true; end
D = ctrl_defs(); G = get_gains(); S = plot_style();
p4 = load_profile(4);
% ---------- sensitivity ----------
cases = {'Nominal', {}};
for f = [-50 -25 25 50], cases(end+1,:) = {sprintf('M, D %+d%%', f), {'M', 0.4*(1+f/100), 'D', 0.03*(1+f/100)}}; end
for f = [-50 50], cases(end+1,:) = {sprintf('T_EV %+d%%', f), {'TEV', 1+f/100}}; end
for f = [-25 25], cases(end+1,:) = {sprintf('K_EV %+d%%', f), {'KEV', 1+f/100}}; end
for f = [-50 50], cases(end+1,:) = {sprintf('T_D, K_D %+d%%', f), {'TD', 2*(1+f/100), 'KD', 0.003*(1+f/100)}}; end
cases(end+1,:) = {'delay 100 ms', {'DELAY', 0.10}}; cases(end+1,:) = {'delay 150 ms', {'DELAY', 0.15}};
fid = fopen('results_robustness.txt', 'w');
fprintf(fid, 'Sensitivity (Scenario 4), objective J\n%-16s', 'Case'); fprintf(fid, ' %11s', D.names{:}); fprintf(fid, '\n');
for c = 1:size(cases,1)
    p = mg_params(cases{c,2}{:}); fprintf(fid, '%-16s', cases{c,1});
    for i = 1:5, fprintf(fid, ' %11.2f', mg_cost(D.code(i), G{i}, p4, p)); end
    fprintf(fid, '\n');
end
% Figure 9
fh = figure('Color','w','Position',[100 100 900 330]);
for s = 1:2
    subplot(1,2,s); hold on; fs = 25*s;
    for f = [0 -fs fs]
        p = mg_params('M', 0.4*(1+f/100), 'D', 0.03*(1+f/100));
        o = mg_simulate(4, G{5}, p, p4.PL, p4.PW, p4.PS, true);
        plot(p4.t, o(1,:), 'LineWidth', 1.1);
    end
    legend('nominal', sprintf('M, D %+d%%', -fs), sprintf('M, D %+d%%', fs)); xlabel('Time (s)'); ylabel('\Deltaf (pu)'); box off; grid on
end
print(fh, '-dpng', '-r200', 'fig_sensitivity.png');
% ---------- delay margin ----------
p1 = load_profile(1); fprintf(fid, '\nDelay margin (s)\n');
for i = 1:5
    dm = NaN;
    for d = 0.05:0.01:1.0
        o = mg_simulate(D.code(i), G{i}, mg_params('DELAY', round(d*100)/100), p1.PL, p1.PW, p1.PS, true);
        df = o(1,:);
        if any(~isfinite(df)) || max(abs(df(p1.t >= 70))) > 0.02 || max(abs(df)) > 1, dm = d - 0.01; break; end
    end
    fprintf(fid, '%-11s %.2f\n', D.names{i}, dm);
end
% ---------- Monte Carlo ----------
if DO_MC
    P = csvread('mc_params.csv', 1, 0); N = size(P,1); J = zeros(N,5);
    for c = 1:N
        p = mg_params('M', P(c,1), 'D', P(c,2), 'TEV', P(c,3), 'KEV', P(c,4), 'DELAY', P(c,5));
        prof = make_scenario(3, 1000 + c);
        for i = 1:5, J(c,i) = mg_cost(D.code(i), G{i}, prof, p); end
        if mod(c, 20) == 0, fprintf('Monte Carlo %d/%d\n', c, N); end
    end
    save('results_montecarlo.mat', 'J', 'P');
    fprintf(fid, '\nMonte Carlo (%d cases)\n%-11s %9s %9s %12s %14s\n', N, 'Controller', 'median J', '95th pct', 'med. red. %', 'prop. better %');
    for i = 1:4
        red = (J(:,i) - J(:,5)) ./ J(:,i) * 100;
        fprintf(fid, '%-11s %9.2f %9.2f %12.1f %14.1f\n', D.names{i}, median(J(:,i)), prctile95(J(:,i)), median(red), 100*mean(J(:,5) < J(:,i)));
    end
    fprintf(fid, '%-11s %9.2f %9.2f\n', 'Proposed', median(J(:,5)), prctile95(J(:,5)));
    fh = figure('Color','w','Position',[100 100 900 350]);
    R = (J(:,1:4) - J(:,5)) ./ J(:,1:4) * 100; mini_boxplot(R, {'vs PID','vs TID','vs FOPID','vs FO-T2F-PID'}, S.col(1:4));
    ylabel('Reduction in J by proposed (%)'); ylim([-35 15]); hold on; plot([0.5 4.5], [0 0], 'k-'); box off
    print(fh, '-dpng', '-r200', 'fig_montecarlo.png');
end
fclose(fid); type('results_robustness.txt');
