%PLOT08_COMPAREOUTPUTS exp08 sonuçlarının tablosu ve figürleri.

projectRoot = fileparts(fileparts(mfilename('fullpath')));
data = load(fullfile(projectRoot, 'results', 'exp08_compareOutputs.mat'));
figureDir = fullfile(projectRoot, 'results', 'figures');
if ~isfolder(figureDir)
    mkdir(figureDir);
end
names = data.detectorNames;
colors = [0.84 0.38 0.30; 0.13 0.40 0.67; 0.20 0.60 0.30; 0.55 0.25 0.65; 0.55 0.55 0.55];
styles = {'-o', '-s', '-^', '-d', '--x'};

% Pd = 0.5 için gereken SNR (küçük olan daha iyi)
curves = {squeeze(data.pd(1,:,:)), squeeze(data.pd(2,:,:)), ...
    squeeze(data.pd(3,:,:)), data.edgePd(:,:,1), data.edgePd(:,:,2)};
curveNames = [data.pdNames, "Kenar yanı, CNR " + data.clutterCnrDb + " dB"];
fprintf('\nPd = 0.5 için gereken SNR (dB), küçük daha iyi\n%-26s', 'Senaryo');
fprintf('%22s', names); fprintf('\n');
for s = 1:numel(curves)
    fprintf('%-26s', curveNames(s));
    for d = 1:numel(names)
        fprintf('%22s', snrAtPd(data.snrDb, curves{s}(d,:), 0.5));
    end
    fprintf('\n');
end
fprintf('\nEn yüksek SNR (%.0f dB) değerinde Pd\n', data.snrDb(end));
for s = 1:numel(curves)
    fprintf('%-26s', curveNames(s));
    fprintf('%22.3f', curves{s}(:, end)); fprintf('\n');
end

fprintf('\nClutter kenarında hedefsiz yanlış alarm oranı (tasarım %.0e)\n', data.designPfa);
for c = 1:numel(data.clutterCnrDb)
    clutterSide = data.offsets > 0;
    fprintf('CNR %2d dB, clutter tarafı ortalama: ', data.clutterCnrDb(c));
    fprintf('%12.2e', mean(data.edgePfa(clutterSide, :, c), 1)); fprintf('\n');
    fprintf('CNR %2d dB, clutter tarafı en kötü : ', data.clutterCnrDb(c));
    fprintf('%12.2e', max(data.edgePfa(clutterSide, :, c), [], 1)); fprintf('\n');
    fprintf('CNR %2d dB, gürültü tarafı ortalama: ', data.clutterCnrDb(c));
    fprintf('%12.2e', mean(data.edgePfa(~clutterSide, :, c), 1)); fprintf('\n');
end

fig = figure('Color', 'w', 'Position', [100 50 1200 700], 'Theme', 'light');
layout = tiledlayout(fig, 2, 3, 'TileSpacing', 'compact');
for s = 1:numel(curves)
    ax = nexttile(layout);
    hold(ax, 'on');
    for d = 1:numel(names)
        plot(ax, data.snrDb, curves{s}(d,:), styles{d}, 'Color', colors(d,:), ...
            'LineWidth', 1.2, 'MarkerSize', 4);
    end
    ylim(ax, [0 1]); grid(ax, 'on'); title(ax, curveNames(s));
    xlabel(ax, 'SNR (dB, RD hücresinde)'); ylabel(ax, 'Pd');
    if s == 1
        legend(ax, names, 'Location', 'northwest', 'FontSize', 8);
    end
end
ax = nexttile(layout);
hold(ax, 'on');
c = numel(data.clutterCnrDb);
floorValue = 0.5 / data.edgeTrials(c);
for d = 1:numel(names)
    plot(ax, data.offsets, max(data.edgePfa(:, d, c), floorValue), styles{d}, ...
        'Color', colors(d,:), 'LineWidth', 1.2, 'MarkerSize', 3);
end
set(ax, 'YScale', 'log'); grid(ax, 'on');
xline(ax, 0.5, 'k:');
yline(ax, data.designPfa, 'k--');
xlabel(ax, 'Kenara göre konum (hücre); >0 clutter tarafı');
ylabel(ax, 'Yanlış alarm oranı');
title(ax, sprintf('Clutter kenarı, CNR %d dB (alt sınır: gözlenmedi)', ...
    data.clutterCnrDb(c)));
title(layout, 'Kalibre dedektörlerin karşılaştırması (tasarım Pfa = 1e-6, 1-D, N = 32)');
exportgraphics(fig, fullfile(figureDir, 'compare_outputs.png'), 'Resolution', 300);
fprintf('\nFigür kaydedildi: %s\n', figureDir);

function text = snrAtPd(snr, pd, level)
% Eğrinin verilen Pd düzeyini ilk geçtiği SNR (doğrusal aradeğerleme)
index = find(pd >= level, 1);
if isempty(index)
    text = "ulaşamıyor";
elseif index == 1
    text = "<" + snr(1);
else
    value = interp1(pd(index-1:index), snr(index-1:index), level);
    text = string(sprintf('%.1f', value));
end
end
