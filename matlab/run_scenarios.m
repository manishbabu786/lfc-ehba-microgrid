%RUN_SCENARIOS Scenarios 1-3: frequency responses (Figs 5-7), power sharing (Fig 8),
% disturbance profiles (Fig 3) and performance tables (Tables 5-6).
D = ctrl_defs(); G = get_gains(); S = plot_style(); p = mg_params();
fid = fopen('results_scenarios.txt', 'w');
for k = 1:3
    prof = load_profile(k); t = prof.t;
    fh = figure('Color','w','Position',[100 100 900 560]);
    ax1 = subplot(2,2,[1 2]); hold on; ax2 = subplot(2,2,3); hold on; ax3 = subplot(2,2,4); hold on;
    fprintf(fid, '\nScenario %d\n%-11s %8s %8s %9s %9s %9s %7s %7s %8s\n', k, 'Controller', 'J', 'ITAE', 'ISE', 'MaxDip', 'MaxRise', 'ts20', 'ts40', 'EVramp');
    h = zeros(1,5);
    for i = 1:5
        m = mg_metrics(D.code(i), G{i}, prof, p); df = m.out(1,:);
        sty = {'Color', S.col{i}, 'LineStyle', S.ls{i}, 'LineWidth', S.lw(i)};
        h(i) = plot(ax1, t, df, sty{:}); plot(ax2, t, df, sty{:}); plot(ax3, t, df, sty{:});
        fprintf(fid, '%-11s %8.4f %8.4f %9.2e %9.4f %9.4f %7.2f %7.2f %8.4f\n', D.names{i}, m.J, m.ITAE, m.ISE, m.US, m.OS, m.ts20, m.ts40, m.EVramp);
        if i == 5 && k == 3, share = m.out; end
    end
    xlim(ax1, [0 80]); xlim(ax2, [19.8 23.5]); xlim(ax3, [39.8 43.5]);
    ylabel(ax1, '\Deltaf (pu)'); ylabel(ax2, '\Deltaf (pu)'); xlabel(ax1, 'Time (s)'); xlabel(ax2, 'Time (s)'); xlabel(ax3, 'Time (s)');
    title(ax2, 'detail 19.8-23.5 s'); title(ax3, 'detail 39.8-43.5 s');
    legend(ax1, h, S.lbl, 'Location', 'northoutside', 'Orientation', 'horizontal', 'FontSize', 7);
    set([ax1 ax2 ax3], 'Box', 'off'); grid(ax1, 'on'); grid(ax2, 'on'); grid(ax3, 'on');
    print(fh, '-dpng', '-r200', sprintf('fig_s%d_df.png', k));
end
fclose(fid); type('results_scenarios.txt');

% Figure 3: disturbance profiles of Scenario 3
prof = load_profile(3); p1 = load_profile(1); fh = figure('Color','w','Position',[100 100 900 560]);
subplot(3,1,1); plot(prof.t, prof.PL, 'Color', S.col{5}); hold on; plot(p1.t, p1.PL, 'k--'); ylabel('\DeltaP_L (pu)'); legend('S3','deterministic part (S1)'); box off
subplot(3,1,2); plot(prof.t, prof.PW, 'Color', S.col{5}); ylabel('\DeltaP_W input (pu)'); box off
subplot(3,1,3); plot(prof.t, prof.PS, 'Color', S.col{5}); ylabel('\DeltaP_S input (pu)'); xlabel('Time (s)'); box off
print(fh, '-dpng', '-r200', 'fig_profiles.png');

% Figure 8: power sharing, proposed controller, Scenario 3
fh = figure('Color','w','Position',[100 100 900 350]); hold on
plot(prof.t, share(3,:), 'Color', S.col{5}, 'LineWidth', 1.2); plot(prof.t, share(7,:), 'Color', S.col{1}, 'LineWidth', 1.2);
plot(prof.t, share(5,:), 'Color', S.col{2}); plot(prof.t, share(4,:), 'Color', [0.416 0.298 0.886]); plot(prof.t, share(6,:), 'Color', [0.925 0.275 0.278]);
plot(prof.t, prof.PL, 'k--', 'LineWidth', 0.8);
legend('EV aggregator P_{EV}', 'RES to bus K_n(P_W+P_S)', 'BESS+FESS', 'DEG P_D', 'Fuel cell P_{FC}', 'load \DeltaP_L', 'Location', 'southoutside', 'Orientation', 'horizontal', 'FontSize', 7);
xlabel('Time (s)'); ylabel('Power deviation (pu)'); box off; grid on
print(fh, '-dpng', '-r200', 'fig_power_sharing.png');
fprintf('Peak |P_EV| in S3: %.4f pu\n', max(abs(share(3,:))));
