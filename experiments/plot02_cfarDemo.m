%PLOT02_CFARDEMO exp02_cfarDemo sonuçlarının figürlerini üretir.
%   1) H3 hız sütununda menzil kesiti ve 1-D CA/OS eşikleri
%   2) Range-Doppler haritası üzerinde dört dedektörün tespitleri

projectRoot = fileparts(fileparts(mfilename('fullpath')));
scene = load(fullfile(projectRoot, 'results', 'exp00_signalChain.mat'));
data = load(fullfile(projectRoot, 'results', 'exp02_cfarDemo.mat'));
figureDir = fullfile(projectRoot, 'results', 'figures');

power = abs(scene.rdMap).^2;
rangeKm = scene.rangeAxis / 1e3;

% --- 1) Menzil kesitleri: her hedefin hız sütunu ve sıfır hız ---
cutVelocity = [scene.targets.velocity, 0];
cutNames = ["H1 hız sütunu", "H2 hız sütunu", "H3 hız sütunu", ...
    "Sıfır hız sütunu (clutter)"];
fig = figure('Color', 'w', 'Position', [100 50 1000 900], 'Theme', 'light');
layout = tiledlayout(fig, numel(cutVelocity), 1, 'TileSpacing', 'compact');
for k = 1:numel(cutVelocity)
    ax = nexttile(layout);
    [~, column] = min(abs(scene.velocityAxis - cutVelocity(k)));
    % Hedef iki Doppler hücresi arasındaysa güçlü olan sütunu seç
    if k <= numel(scene.targets)
        near = find(abs(scene.velocityAxis - cutVelocity(k)) <= ...
            data.velocityTolerance);
        row = abs(scene.rangeAxis - scene.targets(k).range) <= data.rangeTolerance;
        [~, best] = max(max(power(row, near), [], 1));
        column = near(best);
    end
    plot(ax, rangeKm, 10*log10(power(:, column)), 'Color', [0.6 0.6 0.6]);
    hold(ax, 'on');
    plot(ax, rangeKm, 10*log10(data.configs(1).threshold(:, column)), ...
        'Color', [0.84 0.38 0.30], 'LineWidth', 1.2);
    plot(ax, rangeKm, 10*log10(data.configs(2).threshold(:, column)), ...
        'Color', [0.13 0.40 0.67], 'LineWidth', 1.2);
    if k <= numel(scene.targets)
        xline(ax, scene.targets(k).range/1e3, 'k:', sprintf('H%d', k));
    end
    ylim(ax, [-20 55]); xlim(ax, [0 rangeKm(end)]); grid(ax, 'on');
    title(ax, sprintf('%s (%.1f m/s)', cutNames(k), scene.velocityAxis(column)));
    ylabel(ax, 'Güç (dB)');
    if k == 1
        legend(ax, 'Güç', 'CA eşiği', 'OS eşiği', 'Location', 'northeast', ...
            'Orientation', 'horizontal');
    end
end
xlabel(ax, 'Menzil (km)');
title(layout, sprintf('1-D CFAR eşikleri (Pfa = %.0e, N = 32, koruma = 2)', data.pfa));
exportgraphics(fig, fullfile(figureDir, 'cfar_rangeCuts.png'), 'Resolution', 300);

% --- 2) Tespit haritaları ---
fig = figure('Color', 'w', 'Position', [100 50 1100 850], 'Theme', 'light');
layout = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact');
for c = 1:numel(data.configs)
    ax = nexttile(layout);
    plotRangeDoppler(ax, scene.rdMap, scene.rangeAxis, scene.velocityAxis);
    hold(ax, 'on');
    [r, v] = find(data.configs(c).detections);
    plot(ax, scene.velocityAxis(v), rangeKm(r), 'r.', 'MarkerSize', 7);
    plot(ax, [scene.targets.velocity], [scene.targets.range]/1e3, ...
        'wo', 'MarkerSize', 12, 'LineWidth', 1);
    title(ax, sprintf('%s: %d hedef, hedef dışı %d hücre', ...
        data.configs(c).name, nnz(data.configs(c).targetHit), ...
        data.configs(c).otherInClutter + data.configs(c).otherOutside));
end
title(layout, 'Tespitler (kırmızı nokta), gerçek hedefler (beyaz daire)');
exportgraphics(fig, fullfile(figureDir, 'cfar_detections.png'), 'Resolution', 300);

fprintf('Figürler kaydedildi: %s\n', figureDir);
