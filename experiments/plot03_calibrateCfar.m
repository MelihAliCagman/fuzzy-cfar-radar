%PLOT03_CALIBRATECFAR exp03_calibrateCfar sonuçlarının tablosu ve figürü.
%   Analitik ve kalibre eşik çarpanlarını, bağımsız doğrulama verisinde
%   gerçekleşen Pfa değerleriyle birlikte yazdırır ve çizer.

projectRoot = fileparts(fileparts(mfilename('fullpath')));
data = load(fullfile(projectRoot, 'results', 'exp03_calibration.mat'));
figureDir = fullfile(projectRoot, 'results', 'figures');
if ~isfolder(figureDir)
    mkdir(figureDir);
end

windowNames = {data.config.windows.name};
fprintf('\n%-4s %-3s %7s | %9s %9s %8s | %9s %9s  (ölçülen/hedef)\n', ...
    'Pen.', 'Det', 'Hedef', 'analitik', 'kalibre', 'fark dB', ...
    'analitik', 'kalibre');
ratio = data.validationPfa ./ reshape(data.pfaTarget, 1, 1, []);
for w = 1:numel(windowNames)
    for d = 1:numel(data.detectors)
        for p = 1:numel(data.pfaTarget)
            analytic = data.analyticFactor(w, d, p);
            calibrated = data.calibratedFactor(w, d, p);
            fprintf('%-4s %-3s %7.0e | %9.3f %9.3f %8.2f | %9.2f %9.2f\n', ...
                windowNames{w}, data.detectors(d), data.pfaTarget(p), ...
                analytic, calibrated, 10*log10(calibrated/analytic), ...
                ratio(w, d, p, 1), ratio(w, d, p, 2));
        end
    end
end

fig = figure('Color', 'w', 'Position', [100 100 1000 450], 'Theme', 'light');
layout = tiledlayout(fig, 1, numel(windowNames), 'TileSpacing', 'compact');
colors = [0.84 0.38 0.30; 0.13 0.40 0.67];
styles = {'--s', '-o'};          % analitik kesikli, kalibre düz
kinds = ["analitik eşik", "kalibre eşik"];
for w = 1:numel(windowNames)
    ax = nexttile(layout);
    hold(ax, 'on');
    labels = strings(0);
    for kind = 1:2
        for d = 1:numel(data.detectors)
            value = squeeze(ratio(w, d, :, kind));
            errorBar = 2 * squeeze(data.validationStdError(w, d, :, kind)) ...
                ./ data.pfaTarget(:);
            errorbar(ax, data.pfaTarget(:), value, errorBar, styles{kind}, ...
                'Color', colors(d, :), 'LineWidth', 1.2);
            labels(end+1) = data.detectors(d) + ", " + kinds(kind); %#ok<SAGROW>
        end
    end
    yline(ax, 1, 'k:', 'LineWidth', 1);
    set(ax, 'XScale', 'log', 'XDir', 'reverse');
    ylim(ax, [0 5]); grid(ax, 'on');
    xlabel(ax, 'Hedef Pfa');
    ylabel(ax, 'Gerçekleşen Pfa / hedef Pfa');
    title(ax, windowNames{w} + " CFAR");
    legend(ax, labels, 'Location', 'northwest', 'FontSize', 8);
end
title(layout, 'Kalibrasyonun bağımsız veride doğrulanması (ideal = 1, \pm2 standart hata)');
exportgraphics(fig, fullfile(figureDir, 'cfar_calibration.png'), 'Resolution', 300);
fprintf('\nFigür kaydedildi: %s\n', figureDir);
