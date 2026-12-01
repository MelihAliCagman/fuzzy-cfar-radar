%PLOT06_FUZZYDESIGN Mamdani sistemlerini kaydeder ve tasarım figürlerini üretir.
%   İki çıkış seçeneği için .fis dosyalarını fis/ altına yazar; çıkış üyelik
%   fonksiyonlarını ve karar yüzeylerini docs/figures/ altına kaydeder.
%   Önce repo kökünde "startup" çalıştırılmalıdır.

projectRoot = fileparts(fileparts(mfilename('fullpath')));
figureDir = fullfile(projectRoot, 'docs', 'figures');
if ~isfolder(figureDir)
    mkdir(figureDir);
end

outputTypes = ["weight", "correction"];
titles = ["Seçenek A: CA ağırlığı w", "Seçenek B: OS eşiğine düzeltme (dB)"];
setLabels = {["Küçük (OS)", "Orta", "Büyük (CA)"], ["Aynı", "Artır"]};
colors = [0.20 0.45 0.70; 0.85 0.55 0.00; 0.70 0.15 0.15];

mfFigure = figure('Color', 'w', 'Position', [100 100 1100 320], 'Theme', 'light');
mfLayout = tiledlayout(mfFigure, 1, 2, 'TileSpacing', 'compact');
surfaceFigure = figure('Color', 'w', 'Position', [100 100 1100 460], 'Theme', 'light');
surfaceLayout = tiledlayout(surfaceFigure, 1, 2, 'TileSpacing', 'compact');

% Karar yüzeyi ızgarası (verinin yoğunlaştığı bölge)
[ratioGrid, varianceGrid] = meshgrid(linspace(0, 12, 61), linspace(0, 10, 61));

for k = 1:numel(outputTypes)
    fis = buildMamdaniCfar(outputTypes(k));
    writeFIS(fis, fullfile(projectRoot, 'fis', char(fis.Name)));

    ax = nexttile(mfLayout);
    hold(ax, 'on');
    output = fis.Outputs(1);
    x = linspace(output.Range(1), output.Range(2), 1000);
    for j = 1:numel(output.MembershipFunctions)
        plot(ax, x, evalmf(output.MembershipFunctions(j), x), ...
            'LineWidth', 2, 'Color', colors(j, :));
    end
    ylim(ax, [0 1.3]); xlim(ax, output.Range); grid(ax, 'on');
    xlabel(ax, titles(k)); ylabel(ax, 'üyelik derecesi');
    legend(ax, setLabels{k}, 'Location', 'north', 'Orientation', 'horizontal');

    values = evalfis(fis, [ratioGrid(:), varianceGrid(:)]);
    ax = nexttile(surfaceLayout);
    surf(ax, ratioGrid, varianceGrid, reshape(values, size(ratioGrid)), ...
        'EdgeAlpha', 0.15);
    view(ax, -35, 28); grid(ax, 'on'); axis(ax, 'tight');
    xlabel(ax, 'Ön/arka farkı (dB)'); ylabel(ax, 'Normalize varyans');
    zlabel(ax, 'çıkış');
    title(ax, titles(k));
    colorbar(ax);
end

title(mfLayout, 'Mamdani çıkış üyelik fonksiyonları');
title(surfaceLayout, 'Mamdani karar yüzeyleri');
exportgraphics(mfFigure, fullfile(figureDir, 'fuzzy_outputMFs.png'), 'Resolution', 300);
exportgraphics(surfaceFigure, fullfile(figureDir, 'fuzzy_surfaces.png'), 'Resolution', 300);

% Temsilî noktalarda çıkışlar (exp04 medyan değerleri)
cases = ["Yalnız gürültü", "Kenar: clutter tarafı", "Kenar: gürültü tarafı", ...
         "2 karışan hedef", "1 karışan hedef"];
points = [1.4 0.83; 4.2 1.37; 10.8 2.69; 10.3 5.93; 13.3 8.85];
weight = evalfis(buildMamdaniCfar("weight"), points);
correction = evalfis(buildMamdaniCfar("correction"), points);
fprintf('\n%-24s %7s %7s | %8s %14s\n', 'Tipik durum', 'D (dB)', 'V', ...
    'w', 'düzeltme (dB)');
for i = 1:numel(cases)
    fprintf('%-24s %7.1f %7.2f | %8.2f %14.2f\n', cases(i), points(i, :), ...
        weight(i), correction(i));
end
fprintf('\n.fis dosyaları fis/ altına, figürler %s altına kaydedildi.\n', figureDir);

% --- Üstten bakış: aynı yüzeyler, tipik durumlar işaretli ---
mapFigure = figure('Color', 'w', 'Position', [100 100 1100 430], 'Theme', 'light');
mapLayout = tiledlayout(mapFigure, 1, 2, 'TileSpacing', 'compact');
[ratioFine, varianceFine] = meshgrid(linspace(0, 15, 151), linspace(0, 10, 101));
for k = 1:numel(outputTypes)
    values = evalfis(buildMamdaniCfar(outputTypes(k)), ...
        [ratioFine(:), varianceFine(:)]);
    ax = nexttile(mapLayout);
    imagesc(ax, ratioFine(1,:), varianceFine(:,1), ...
        reshape(values, size(ratioFine)));
    axis(ax, 'xy'); hold(ax, 'on'); colorbar(ax);
    plot(ax, points(:,1), points(:,2), 'ko', 'MarkerFaceColor', 'w', ...
        'MarkerSize', 17);
    text(ax, points(:,1), points(:,2), string(1:size(points,1)), ...
        'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'Color', 'k');
    xlabel(ax, 'Ön/arka farkı (dB)'); ylabel(ax, 'Normalize varyans');
    title(ax, titles(k));
end
title(mapLayout, strjoin(string(1:numel(cases)) + ": " + cases, "   "), ...
    'FontSize', 9);
exportgraphics(mapFigure, fullfile(figureDir, 'fuzzy_decisionMaps.png'), 'Resolution', 300);
