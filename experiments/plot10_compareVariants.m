%PLOT10_COMPAREVARIANTS Durulaştırma/Sugeno tabloları ve figürleri.
%   Önce exp10_compareVariants çalıştırılmalıdır.

projectRoot = fileparts(fileparts(mfilename('fullpath')));
data = load(fullfile(projectRoot, 'results', 'exp10_compareVariants.mat'));
result = data.result;
names = data.detectorNames;

curves = {squeeze(result.pd(1,:,:)), squeeze(result.pd(2,:,:)), ...
    squeeze(result.pd(3,:,:)), result.edgePd(:,:,1), result.edgePd(:,:,2)};
curveNames = [result.pdNames, "Kenar yanı " + result.clutterCnrDb + " dB"];

needed = nan(numel(names), numel(curves));
for s = 1:numel(curves)
    for d = 1:numel(names)
        needed(d, s) = snrAtPd(result.snrDb, curves{s}(d, :), 0.5);
    end
end
fprintf('\nPd = 0.5 için gereken SNR (dB), küçük daha iyi\n%-18s', 'Dedektör');
fprintf('%18s', curveNames); fprintf('\n');
for d = 1:numel(names)
    fprintf('%-18s', names(d)); fprintf('%18.2f', needed(d, :)); fprintf('\n');
end

clutterSide = result.offsets > 0;
edgeMean = squeeze(mean(result.edgePfa(clutterSide, :, :), 1));
fprintf('\nKenarın clutter tarafında ortalama yanlış alarm (tasarım %.0e)\n', data.designPfa);
fprintf('%-18s', 'Dedektör'); fprintf('%12s', "CNR " + result.clutterCnrDb + " dB"); fprintf('\n');
for d = 1:numel(names)
    fprintf('%-18s', names(d)); fprintf('%12.2e', edgeMean(d, :)); fprintf('\n');
end

fprintf('\nHesaplama süresi (evalfis, %d hücre, %d tekrarın medyanı)\n', ...
    data.numTimed, data.numRepeats);
for k = 1:numel(data.variantNames)
    fprintf('%-18s %8.2f us/hücre  (centroid''in %.2f katı)\n', ...
        data.variantNames(k), 1e6*data.evalTime(k), ...
        data.evalTime(k)/data.evalTime(1));
end

% --- Figür 1: karar kesitleri (docs) ---
[systems, variantNames] = cfarVariants();
colors = lines(numel(systems));
styles = {'-', '--', '-', ':', '-.', '--'};
widths = [2.6 1.6 1.4 1.8 1.8 1.4];
slice = figure('Color', 'w', 'Position', [100 100 1100 380], 'Theme', 'light');
layout = tiledlayout(slice, 1, 2, 'TileSpacing', 'compact');
ratio = linspace(0, 8, 801).';
variance = linspace(0, 8, 801).';
sliceInputs = {[ratio, 0.5*ones(size(ratio))], [13*ones(size(variance)), variance]};
sliceAxis = {ratio, variance};
labels = ["Ön/arka farkı D (dB)   [V = 0.5]", "Normalize varyans V   [D = 13 dB]"];
for p = 1:2
    ax = nexttile(layout);
    hold(ax, 'on');
    for k = 1:numel(systems)
        plot(ax, sliceAxis{p}, evalfis(systems{k}, sliceInputs{p}), styles{k}, ...
            'Color', colors(k, :), 'LineWidth', widths(k));
    end
    grid(ax, 'on'); xlabel(ax, labels(p)); ylabel(ax, 'Eşik düzeltmesi (dB)');
    ylim(ax, [-1.7 4.7]);
    if p == 1
        legend(ax, variantNames, 'Location', 'northwest', 'FontSize', 8);
    end
end
title(layout, 'Aynı kural tabanı, farklı çıkarım/durulaştırma: karar kesitleri');
exportgraphics(slice, fullfile(projectRoot, 'docs', 'figures', ...
    'fuzzy_variantSlices.png'), 'Resolution', 300);

% --- Figür 2: performans farkları ---
fig = figure('Color', 'w', 'Position', [100 100 1100 420], 'Theme', 'light');
layout = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
variantRows = 3:numel(names);
reference = 3;                              % Mamdani centroid
ax = nexttile(layout);
bar(ax, categorical(curveNames, curveNames), ...
    (needed(variantRows, :) - needed(reference, :)).');
grid(ax, 'on'); ylabel(ax, 'Centroid''e göre SNR farkı (dB), eksi daha iyi');
legend(ax, names(variantRows), 'Location', 'best', 'FontSize', 8);
title(ax, 'Pd = 0.5 için gereken SNR farkı');
ax = nexttile(layout);
bar(ax, categorical(names(variantRows), names(variantRows)), 1e6*data.evalTime);
grid(ax, 'on'); ylabel(ax, 'evalfis süresi (\mus / hücre)');
title(ax, 'Hesaplama süresi');
figureDir = fullfile(projectRoot, 'results', 'figures');
exportgraphics(fig, fullfile(figureDir, 'compare_variants.png'), 'Resolution', 300);
fprintf('\nFigürler kaydedildi.\n');

function value = snrAtPd(snr, pd, level)
% Eğrinin verilen Pd düzeyini ilk geçtiği SNR (doğrusal aradeğerleme)
index = find(pd >= level, 1);
if isempty(index) || index == 1
    value = NaN;
else
    value = interp1(pd(index-1:index), snr(index-1:index), level);
end
end
