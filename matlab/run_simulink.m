%RUN_SIMULINK Build (if needed) and simulate the Simulink model for all five
% controllers, then compare with the script simulator mg_simulate.m.
% Change SCEN (1-4) to pick the disturbance scenario.
if ~exist('SCEN', 'var'), SCEN = 3; end
mdl = 'mg_lfc_ehba';
if ~exist([mdl '.slx'], 'file'), build_mg_simulink(mdl); end
load_system(mdl);
D = ctrl_defs(); G = get_gains(); S = plot_style(); prof = load_profile(SCEN);
fprintf('\nScenario %d\n%-11s %10s %10s %10s %10s\n', SCEN, 'Controller', 'J Simulink', 'J script', 'ITAE', 'EV ramp');
fh = figure('Color', 'w', 'Position', [100 100 950 600]);
ax1 = subplot(2,2,[1 2]); hold(ax1, 'on'); ax2 = subplot(2,2,3); hold(ax2, 'on'); ax3 = subplot(2,2,4); hold(ax3, 'on');
h = gobjects(1,5);
for i = 1:5
    sim_setup(i, SCEN, G);
    out = sim(mdl);
    df = out.get('df_out'); u = out.get('u_out'); t = (0:numel(df)-1)'*0.01;
    itae = sum(t.*abs(df))*0.01; jdu = sum((diff([0; u])/0.01).^2)*0.01; J = itae + 1e-2*jdu;
    Jm = mg_cost(D.code(i), G{i}, prof);
    fprintf('%-11s %10.4f %10.4f %10.4f %10.4f\n', D.names{i}, J, Jm, itae, sqrt(jdu/t(end)));
    sty = {'Color', S.col{i}, 'LineStyle', S.ls{i}, 'LineWidth', S.lw(i)};
    h(i) = plot(ax1, t, df, sty{:}); plot(ax2, t, df, sty{:}); plot(ax3, t, df, sty{:});
end
lg = legend(ax1, h, S.lbl, 'Location', 'northoutside', 'FontSize', 8);
try, lg.NumColumns = 3; catch, end
xlim(ax1, [0 80]); xlabel(ax1, 'Time (s)'); ylabel(ax1, '\Deltaf (pu)');
title(ax1, sprintf('Simulink model, Scenario %d', SCEN));
xlim(ax2, [19.8 23.5]); title(ax2, 'detail 19.8-23.5 s'); xlabel(ax2, 'Time (s)'); ylabel(ax2, '\Deltaf (pu)');
xlim(ax3, [39.8 43.5]); title(ax3, 'detail 39.8-43.5 s'); xlabel(ax3, 'Time (s)');
for a = [ax1 ax2 ax3], grid(a, 'on'); box(a, 'off'); end
print(fh, '-dpng', '-r300', sprintf('fig_simulink_s%d.png', SCEN));
fprintf('Saved fig_simulink_s%d.png\n', SCEN);
sim_setup(5, SCEN, G);   % leave the proposed controller selected
