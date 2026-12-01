%PLOT04_FUZZYINPUTS exp04_fuzzyInputs sonuçlarının tablosu ve figürleri.
%   1) Her aday giriş için senaryolara göre dağılımlar
%   2) İki girişli düzlemde senaryoların konumu

projectRoot = fileparts(fileparts(mfilename('fullpath')));
data = load(fullfile(projectRoot, 'results', 'exp04_fuzzyInputs.mat'));
figureDir = fullfile(projectRoot, 'results', 'figures');
if ~isfolder(figureDir)
    mkdir(figureDir);
end

labels = ["Ön/arka ortalama oranı (dB)", "Normalize varyans", ...
    "Ortalama / sıra istatistiği (dB)", "Yarım pencere varyansının büyüğü"];
limits = {[0 30], [0 14], [-4 22], [0 12]};

for f = 1:numel(data.featureNames)
    fprintf('\n%s\n', labels(f));
    fprintf('  %-24s %7s %7s %7s %7s %7s %6s\n', 'Senaryo', '%5', '%25', ...
        'medyan', '%75', '%95', 'AUC');
    for s = 1:numel(data.scenarioNames)
        fprintf('  %-24s %7.2f %7.2f %7.2f %7.2f %7.2f %6.2f\n', ...
            data.scenarioNames(s), squeeze(data.quantiles(s, f, :)), ...
            data.auc(s, f));
    end
end

colors = [0.35 0.35 0.35; 0.90 0.60 0.00; 0.80 0.30 0.15; ...
          0.13 0.40 0.67; 0.45 0.20 0.60];

% --- 1) dağılımlar ---
fig = figure('Color', 'w', 'Position', [100 50 1100 750], 'Theme', 'light');
layout = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact');
for f = 1:numel(data.featureNames)
    ax = nexttile(layout);
    hold(ax, 'on');
    edges = linspace(limits{f}(1), limits{f}(2), 90);
    for s = 1:numel(data.scenarioNames)
        histogram(ax, data.samples{s}(:, f), edges, ...
            'Normalization', 'pdf', 'DisplayStyle', 'stairs', ...
            'EdgeColor', colors(s, :), 'LineWidth', 1.2);
    end
    xlim(ax, limits{f}); grid(ax, 'on');
    xlabel(ax, labels(f)); ylabel(ax, 'olasılık yoğunluğu');
    if f == 1
        legend(ax, data.scenarioNames, 'Location', 'northeast', 'FontSize', 8);
    end
end
title(layout, 'Aday bulanık girişlerin ortamlara göre dağılımı');
exportgraphics(fig, fullfile(figureDir, 'fuzzy_inputHistograms.png'), 'Resolution', 300);

% --- 2) iki girişli düzlem ---
pairs = [1 2; 1 3];
fig = figure('Color', 'w', 'Position', [100 50 1100 460], 'Theme', 'light');
layout = tiledlayout(fig, 1, size(pairs, 1), 'TileSpacing', 'compact');
for p = 1:size(pairs, 1)
    ax = nexttile(layout);
    hold(ax, 'on');
    for s = 1:numel(data.scenarioNames)
        count = min(1200, size(data.samples{s}, 1));
        scatter(ax, data.samples{s}(1:count, pairs(p,1)), ...
            data.samples{s}(1:count, pairs(p,2)), 5, colors(s, :), ...
            'filled', 'MarkerFaceAlpha', 0.35);
    end
    xlim(ax, limits{pairs(p,1)}); ylim(ax, limits{pairs(p,2)}); grid(ax, 'on');
    xlabel(ax, labels(pairs(p,1))); ylabel(ax, labels(pairs(p,2)));
    if p == 1
        legend(ax, data.scenarioNames, 'Location', 'northeast', 'FontSize', 8);
    end
end
title(layout, 'İki girişli düzlemde ortamlar');
exportgraphics(fig, fullfile(figureDir, 'fuzzy_inputPlane.png'), 'Resolution', 300);

fprintf('\nFigürler kaydedildi: %s\n', figureDir);
