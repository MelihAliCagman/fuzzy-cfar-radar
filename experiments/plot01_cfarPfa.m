%PLOT01_CFARPFA exp01_cfarPfa sonuçlarının tablosunu ve figürünü üretir.
%   results/exp01_cfarPfa.mat dosyasını okur; gerçekleşen/tasarım Pfa
%   tablosunu yazdırır, figürü results/figures/ altına kaydeder.

projectRoot = fileparts(fileparts(mfilename('fullpath')));
data = load(fullfile(projectRoot, 'results', 'exp01_cfarPfa.mat'));
figureDir = fullfile(projectRoot, 'results', 'figures');
if ~isfolder(figureDir)
    mkdir(figureDir);
end

fprintf('\n%-20s %-4s %-3s %9s %11s %11s %8s %7s\n', 'Veri', 'Pen.', ...
    'Det', 'Tasarım', 'Ölçülen', 'Std. hata', 'Oran', 'Alarm');
for s = 1:numel(data.sources)
    for w = 1:numel(data.windows)
        for d = 1:numel(data.detectors)
            for p = 1:numel(data.pfaDesign)
                measured = data.pfaMeasured(s, w, d, p);
                fprintf('%-20s %-4s %-3s %9.0e %11.3e %11.1e %8.2f %7d\n', ...
                    data.sources(s), data.windows(w).name, ...
                    data.detectors(d), data.pfaDesign(p), measured, ...
                    data.pfaStdError(s, w, d, p), ...
                    measured / data.pfaDesign(p), ...
                    data.alarmCount(s, w, d, p));
            end
        end
    end
end

fig = figure('Color', 'w', 'Position', [100 100 1000 480], 'Theme', 'light');
layout = tiledlayout(fig, 1, numel(data.windows), 'TileSpacing', 'compact');
colors = [0.84 0.38 0.30; 0.13 0.40 0.67];
styles = {'--s', '-o'};   % kaynak: bağımsız kesikli, zincir düz
for w = 1:numel(data.windows)
    ax = nexttile(layout);
    hold(ax, 'on');
    labels = strings(0);
    for s = 1:numel(data.sources)
        for d = 1:numel(data.detectors)
            measured = squeeze(data.pfaMeasured(s, w, d, :));
            errorBar = 2 * squeeze(data.pfaStdError(s, w, d, :));
            measured(measured == 0) = NaN;   % log eksende gösterilemez
            lower = min(errorBar, 0.99*measured);
            errorbar(ax, data.pfaDesign(:), measured, lower, errorBar, ...
                styles{s}, 'Color', colors(d, :), 'LineWidth', 1.2);
            labels(end+1) = data.detectors(d) + ", " + data.sources(s); %#ok<SAGROW>
        end
    end
    plot(ax, data.pfaDesign, data.pfaDesign, 'k:', 'LineWidth', 1);
    labels(end+1) = "İdeal (ölçülen = tasarım)"; %#ok<SAGROW>
    set(ax, 'XScale', 'log', 'YScale', 'log', 'XDir', 'reverse');
    grid(ax, 'on');
    xlabel(ax, 'Tasarım Pfa');
    ylabel(ax, 'Gerçekleşen Pfa');
    title(ax, sprintf('%s CFAR, N = %d eğitim hücresi', ...
        data.windows(w).name, data.windows(w).numCells));
    legend(ax, labels, 'Location', 'southwest', 'FontSize', 8);
end
title(layout, 'Homojen gürültüde gerçekleşen Pfa (hata çubukları: \pm2 standart hata)');
exportgraphics(fig, fullfile(figureDir, 'cfar_pfa.png'), 'Resolution', 300);
fprintf('\nFigür kaydedildi: %s\n', figureDir);
