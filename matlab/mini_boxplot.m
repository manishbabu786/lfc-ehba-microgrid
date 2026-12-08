function mini_boxplot(R, labels, cols)
%MINI_BOXPLOT Box plot without the Statistics Toolbox (Tukey whiskers, 1.5 IQR).
hold on
for i = 1:size(R,2)
    x = sort(R(:,i)); q = interp1(linspace(0,1,numel(x)), x, [0.25 0.5 0.75]);
    iqr = q(3) - q(1); lo = min(x(x >= q(1) - 1.5*iqr)); hi = max(x(x <= q(3) + 1.5*iqr));
    fill(i + [-0.25 0.25 0.25 -0.25], [q(1) q(1) q(3) q(3)], cols{i}, 'FaceAlpha', 0.75, 'EdgeColor', 'k');
    plot(i + [-0.25 0.25], [q(2) q(2)], 'k-', 'LineWidth', 1.5);
    plot([i i], [hi q(3)], 'k-', [i i], [lo q(1)], 'k-', i + [-0.1 0.1], [hi hi], 'k-', i + [-0.1 0.1], [lo lo], 'k-');
    out = x(x < lo | x > hi); plot(i*ones(size(out)), out, 'ko', 'MarkerSize', 3);
end
set(gca, 'XTick', 1:size(R,2), 'XTickLabel', labels); xlim([0.5 size(R,2) + 0.5]);
end
