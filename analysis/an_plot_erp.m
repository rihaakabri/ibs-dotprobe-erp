function an_plot_erp(file, times, waves, titles, group, a, marks, windows)
% AN_PLOT_ERP  Group averages with 95% confidence bands, one panel per wave.
%   waves    cell array, each participants x samples
%   marks    {time, label; ...} dotted vertical lines
%   windows  {name, [from to]; ...} shaded component windows
col  = [37 125 224; 244 114 48; 0 184 148] / 255;
dash = {'-', '--', ':'};
grey = [0.40 0.40 0.40];
nP = numel(waves);  nC = min(2, nP);  nR = ceil(nP / nC);
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [50 50 560*nC 330*nR], ...
             'PaperUnits', 'inches', 'PaperPosition', [0 0 5.6*nC 3.3*nR]);
G = numel(a.groups);
m = cell(nP, G);  h = m;  top = 0;
for k = 1:nP
    for g = 1:G
        x = waves{k}(strcmp(group, a.groups{g}), :);  n = size(x, 1);
        m{k, g} = mean(x, 1);
        h{k, g} = an_dist('tcrit', 0.05, n - 1) * std(x, 0, 1) / sqrt(n);
        top = max([top, abs(m{k, g}) + h{k, g}]);
    end
end
top = 1.5 * top;                                         % room for labels and legend
for k = 1:nP
    row = ceil(k / nC);  c = k - (row - 1) * nC;
    ax = axes('Position', [(c - 1 + 0.12) / nC, 1 - (row - 0.18) / nR, 0.84 / nC, 0.70 / nR]);
    hold(ax, 'on');
    for w = 1:size(windows, 1)
        z = windows{w, 2};
        patch(z([1 2 2 1]), top * [-1 -1 1 1], [0.93 0.93 0.93], 'EdgeColor', 'w', 'LineWidth', 2);
        text(mean(z), (0.98 - 0.09 * mod(w - 1, 2)) * top, windows{w, 1}, 'HorizontalAlignment', 'center', ...
             'VerticalAlignment', 'top', 'FontSize', 8, 'Color', grey);
    end
    for g = 1:G                                        % bands under every line
        patch([times fliplr(times)], [m{k, g} - h{k, g}, fliplr(m{k, g} + h{k, g})], ...
              col(g, :), 'EdgeColor', 'none', 'FaceAlpha', 0.2);
    end
    plot(times([1 end]), [0 0], 'Color', grey);
    plot([0 0], top * [-1 1], 'Color', grey);
    for q = 1:size(marks, 1)
        if marks{q, 1} < times(end)
            plot(marks{q, 1} * [1 1], top * [-1 1], ':', 'Color', [0.1 0.1 0.1]);
            text(marks{q, 1} + 8, -0.98 * top, marks{q, 2}, 'FontSize', 8, 'Color', grey, ...
                 'VerticalAlignment', 'bottom');
        end
    end
    line = zeros(1, G);  name = cell(1, G);
    for g = 1:G
        line(g) = plot(times, m{k, g}, dash{g}, 'Color', col(g, :), 'LineWidth', 2);
        name{g} = sprintf('%s (n = %d)', a.groups{g}, sum(strcmp(group, a.groups{g})));
    end
    xlim(times([1 end]));  ylim(top * [-1 1]);
    title(titles{k}, 'FontWeight', 'normal', 'Interpreter', 'none');
    if k > nP - nC, xlabel('Time from picture onset (ms)'); end
    if mod(k, nC) == 1 || nC == 1, ylabel('Amplitude (\muV)'); end
    if k == 1, legend(line, name, 'Location', 'southwest'); legend('boxoff'); end
    set(ax, 'Box', 'off', 'Layer', 'top');
end
print(fig, file, '-dpng', '-r200');
close(fig);
end
