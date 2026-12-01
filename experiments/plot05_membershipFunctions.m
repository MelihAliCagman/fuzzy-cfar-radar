%PLOT05_MEMBERSHIPFUNCTIONS Giriş üyelik fonksiyonları ve ölçülen veriler.
%   Her girişin üyelik fonksiyonlarını, exp04_fuzzyInputs verisindeki
%   dağılımlarla aynı eksende alt alta çizer (docs/figures/) ve her
%   ortamın kümelere ortalama üyeliğini yazdırır.
%   Önce "startup" ve exp04_fuzzyInputs çalıştırılmalıdır.

projectRoot = fileparts(fileparts(mfilename('fullpath')));
data = load(fullfile(projectRoot, 'results', 'exp04_fuzzyInputs.mat'));
figureDir = fullfile(projectRoot, 'docs', 'figures');
if ~isfolder(figureDir)
    mkdir(figureDir);
end

fis = addCfarInputs(mamfis);
inputLabels = ["Ön/arka ortalama farkı (dB)", "Normalize varyans"];
setLabels = {["Küçük", "Büyük"], ["Düşük", "Orta", "Yüksek"]};
displayLimit = [20 12];            % veri bu aralıkta yoğunlaşıyor
setColors = [0.20 0.55 0.30; 0.85 0.55 0.00; 0.70 0.15 0.15];
dataColors = [0.35 0.35 0.35; 0.90 0.60 0.00; 0.80 0.30 0.15; ...
              0.13 0.40 0.67; 0.45 0.20 0.60];

fig = figure('Color', 'w', 'Position', [100 50 1100 650], 'Theme', 'light');
layout = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact');
for k = 1:2
    ax = nexttile(layout, k);
    hold(ax, 'on');
    x = linspace(0, displayLimit(k), 1000);
    sets = fis.Inputs(k).MembershipFunctions;
    if numel(sets) == 2
        colorIndex = [1 3];
    else
        colorIndex = 1:3;
    end
    for j = 1:numel(sets)
        plot(ax, x, evalmf(sets(j), x), 'LineWidth', 2, ...
            'Color', setColors(colorIndex(j), :));
    end
    ylim(ax, [0 1.25]); xlim(ax, [0 displayLimit(k)]); grid(ax, 'on');
    ylabel(ax, 'üyelik derecesi');
    title(ax, inputLabels(k));
    legend(ax, setLabels{k}, 'Location', 'north', 'Orientation', 'horizontal');

    ax = nexttile(layout, k + 2);
    hold(ax, 'on');
    edges = linspace(0, displayLimit(k), 90);
    for s = 1:numel(data.scenarioNames)
        histogram(ax, data.samples{s}(:, k), edges, 'Normalization', 'pdf', ...
            'DisplayStyle', 'stairs', 'EdgeColor', dataColors(s, :));
    end
    xlim(ax, [0 displayLimit(k)]); grid(ax, 'on');
    xlabel(ax, inputLabels(k)); ylabel(ax, 'ölçülen yoğunluk');
    if k == 2
        legend(ax, data.scenarioNames, 'Location', 'northeast', 'FontSize', 8);
    end
end
title(layout, 'Giriş üyelik fonksiyonları (üst) ve ortamların ölçülen dağılımları (alt)');
exportgraphics(fig, fullfile(figureDir, 'fuzzy_inputMFs.png'), 'Resolution', 300);

% Her ortamdaki örneklerin kümelere ortalama üyeliği
fprintf('\nOrtalama üyelik (satır: ortam)\n');
fprintf('%-24s | %6s %6s | %6s %6s %6s\n', 'Ortam', 'Küçük', 'Büyük', ...
    'Düşük', 'Orta', 'Yüksek');
for s = 1:numel(data.scenarioNames)
    meanMembership = [];
    for k = 1:2
        range = fis.Inputs(k).Range;
        values = min(max(data.samples{s}(:, k), range(1)), range(2));
        for j = 1:numel(fis.Inputs(k).MembershipFunctions)
            meanMembership(end+1) = mean(evalmf( ...
                fis.Inputs(k).MembershipFunctions(j), values)); %#ok<SAGROW>
        end
    end
    fprintf('%-24s | %6.2f %6.2f | %6.2f %6.2f %6.2f\n', ...
        data.scenarioNames(s), meanMembership);
end
fprintf('\nFigür kaydedildi: %s\n', figureDir);
