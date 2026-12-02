%PLOT11_MONTECARLO exp11 sonuçlarının tabloları ve figürleri.
%   Güven aralıkları: CPI'lar üzerinden bootstrap (%95) veya ± 2 standart
%   hata. Önce exp11_monteCarlo çalıştırılmalıdır.

projectRoot = fileparts(fileparts(mfilename('fullpath')));
data = load(fullfile(projectRoot, 'results', 'exp11_monteCarlo.mat'));
pfaData = load(fullfile(projectRoot, 'results', 'exp11_realizedPfa.mat'));
result = data.result;
names = data.detectorNames;
numDetectors = numel(names);
mainDetectors = 1:5;                          % CA, OS, A, B Mamdani, B Sugeno
raiseIndex = 6:numDetectors;                  % OS + k dB
figureDirs = {fullfile(projectRoot, 'results', 'figures'), ...
              fullfile(projectRoot, 'docs', 'figures')};
for k = 1:numel(figureDirs)
    if ~isfolder(figureDirs{k})
        mkdir(figureDirs{k});
    end
end
rng(1, 'twister');
numBootstrap = 300;
snrDb = result.snrDb;

% ============ 1) Gerçekleşen Pfa ============
fprintf('Gerçekleşen Pfa, ölçülen / hedef (± 2 standart hata), %d CPI\n', pfaData.numCpiPfa);
fprintf('%-22s %20s %20s\n', 'Dedektör', '1e-4', '1e-6');
for d = 1:numDetectors
    fprintf('%-22s', names(d));
    for p = 1:numel(pfaData.pfaList)
        fprintf(' %9.2f ± %-8.2f', pfaData.realizedPfa(d, p)/pfaData.pfaList(p), ...
            2*pfaData.realizedPfaStdError(d, p)/pfaData.pfaList(p));
    end
    fprintf('\n');
end

% ============ 2) Pd: Pd = 0.5 için SNR ve bootstrap aralığı ============
scenarioNames = [result.pdNames, "Kenar yanı, CNR " + result.clutterCnrDb + " dB"];
numScenarios = numel(scenarioNames);
curves = zeros(numScenarios, numDetectors, numel(snrDb));
for s = 1:3
    curves(s, :, :) = result.pd(s, :, :);
end
curves(4, :, :) = result.edgePd(:, :, 1);
curves(5, :, :) = result.edgePd(:, :, 2);

needed = nan(numScenarios, numDetectors);
neededCi = nan(numScenarios, numDetectors, 2);
for s = 1:numScenarios
    [counts, trialsPerCpi] = cpiCounts(result, s);       % [CPI x det x SNR]
    n = size(counts, 1);
    for d = 1:numDetectors
        needed(s, d) = snrAtPd(snrDb, squeeze(curves(s, d, :)).', 0.5);
    end
    boot = nan(numBootstrap, numDetectors);
    for b = 1:numBootstrap
        idx = randi(n, n, 1);
        pdBoot = squeeze(sum(counts(idx, :, :), 1)) / (n * trialsPerCpi);
        for d = 1:numDetectors
            boot(b, d) = snrAtPd(snrDb, pdBoot(d, :), 0.5);
        end
    end
    for d = 1:numDetectors
        neededCi(s, d, :) = prctile(boot(:, d), [2.5 97.5]);
    end
end
fprintf('\nPd = 0.5 için gereken SNR (dB), küçük daha iyi. Parantez: %%95 bootstrap aralığı\n');
for s = 1:numScenarios
    fprintf('\n%s\n', scenarioNames(s));
    for d = 1:numDetectors
        fprintf('  %-22s %6.2f  (%6.2f - %6.2f)\n', names(d), needed(s, d), ...
            neededCi(s, d, 1), neededCi(s, d, 2));
    end
end

% ============ 3) Clutter kenarında yanlış alarm sayısı ============
numCnr = numel(result.clutterCnrDb);
alarmMean = zeros(numDetectors, numCnr, 2);
alarmSe = zeros(numDetectors, numCnr, 2);
for c = 1:numCnr
    rows = result.edgeCnrIndex == c;
    for side = 1:2
        values = result.edgeAlarmCpi(rows, :, side);
        alarmMean(:, c, side) = mean(values, 1).';
        alarmSe(:, c, side) = std(values, 0, 1).' / sqrt(size(values, 1));
    end
end
cellsPerSide = sum(result.offsets > 0) * 64;
fprintf('\nKenarın clutter tarafında CPI başına ortalama yanlış alarm sayısı (± 2 standart hata)\n');
fprintf('(CPI başına %d test hücresi; tasarım Pfa %.0e için homojen beklenti %.3f)\n', ...
    cellsPerSide, data.pfaList(2), cellsPerSide*data.pfaList(2));
fprintf('%-22s %22s %22s %12s\n', 'Dedektör', "CNR " + result.clutterCnrDb(1) + " dB", ...
    "CNR " + result.clutterCnrDb(2) + " dB", 'OS / bu');
for d = 1:numDetectors
    fprintf('%-22s', names(d));
    for c = 1:numCnr
        fprintf(' %10.4f ± %-9.4f', alarmMean(d, c, 1), 2*alarmSe(d, c, 1));
    end
    fprintf(' %5.1f %5.1f\n', alarmMean(2, 1, 1)/alarmMean(d, 1, 1), ...
        alarmMean(2, 2, 1)/alarmMean(d, 2, 1));
end
fprintf('Gürültü tarafında toplam alarm (tüm CPI''lar, dedektör sırasıyla): %s\n', ...
    mat2str(squeeze(sum(result.edgeAlarmCpi(:, :, 2), 1))));

% ============ 4) Kontrol: OS'yi her yerde yükseltmek ============
fprintf('\nKontrol: B (Mamdani) ile aynı kenar alarmına (CNR 20 dB) sahip OS + k dB\n');
raiseDb = [0 data.raiseDb];
osAlarm = [alarmMean(2, 2, 1); alarmMean(raiseIndex, 2, 1)];
osNeeded = [needed(:, 2), needed(:, raiseIndex)];          % [senaryo x k]
bAlarm = alarmMean(4, 2, 1);
positive = osAlarm > 0;                      % alarm gözlenmeyen k'lar eşleşmeye girmez
if nnz(positive) >= 2 && bAlarm > 0 && bAlarm < osAlarm(1) ...
        && bAlarm > min(osAlarm(positive))
    matchedRaise = interp1(log(osAlarm(positive)), raiseDb(positive).', log(bAlarm));
    matchedNeeded = zeros(numScenarios, 1);
    for s = 1:numScenarios
        matchedNeeded(s) = interp1(raiseDb, osNeeded(s, :), matchedRaise);
    end
    fprintf('Eşleşen yükseltme: %.2f dB\n', matchedRaise);
    fprintf('%-24s %12s %12s %12s\n', 'Senaryo', 'OS (dB)', 'OS+k (dB)', 'B (dB)');
    for s = 1:numScenarios
        fprintf('%-24s %12.2f %12.2f %12.2f\n', scenarioNames(s), needed(s, 2), ...
            matchedNeeded(s), needed(s, 4));
    end
else
    fprintf('B''nin alarm düzeyi OS + k aralığında değil; eşleştirme yapılamadı.\n');
end

% ============ Figür 1: Pd eğrileri ============
colors = [0.84 0.38 0.30; 0.13 0.40 0.67; 0.20 0.60 0.30; 0.55 0.25 0.65; 0.95 0.60 0.10];
styles = {'-o', '-s', '-^', '-d', '--x'};
fig = figure('Color', 'w', 'Position', [100 50 1200 700], 'Theme', 'light');
layout = tiledlayout(fig, 2, 3, 'TileSpacing', 'compact');
for s = 1:numScenarios
    ax = nexttile(layout);
    hold(ax, 'on');
    for d = mainDetectors
        plot(ax, snrDb, squeeze(curves(s, d, :)), styles{d}, 'Color', colors(d, :), ...
            'LineWidth', 1.2, 'MarkerSize', 4);
    end
    yline(ax, 0.5, 'k:');
    ylim(ax, [0 1]); grid(ax, 'on'); title(ax, scenarioNames(s));
    xlabel(ax, 'SNR (dB, RD hücresinde)'); ylabel(ax, 'Pd');
    if s == 1
        legend(ax, names(mainDetectors), 'Location', 'southeast', 'FontSize', 8);
    end
end
ax = nexttile(layout);
hold(ax, 'on');
c = numCnr;
floorValue = 0.5 / result.edgeTrials(c);
for d = mainDetectors
    plot(ax, result.offsets, max(result.edgePfa(:, d, c), floorValue), styles{d}, ...
        'Color', colors(d, :), 'LineWidth', 1.2, 'MarkerSize', 3);
end
set(ax, 'YScale', 'log'); grid(ax, 'on');
xline(ax, 0.5, 'k:'); yline(ax, data.pfaList(2), 'k--');
xlabel(ax, 'Kenara göre konum (hücre); >0 clutter tarafı');
ylabel(ax, 'Yanlış alarm oranı');
title(ax, sprintf('Clutter kenarı, CNR %d dB (alt sınır: gözlenmedi)', result.clutterCnrDb(c)));
title(layout, sprintf('Monte Carlo (tohum %d; %d Pd CPI, %d kenar CPI), tasarım Pfa = 1e-6', ...
    data.evaluationSeed, data.numCpiPd, data.numCpiEdge));
saveBoth(fig, figureDirs, 'mc_pdCurves.png');

% ============ Figür 2: gerçekleşen Pfa ============
fig = figure('Color', 'w', 'Position', [100 100 1100 400], 'Theme', 'light');
layout = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
for p = 1:numel(pfaData.pfaList)
    ax = nexttile(layout);
    ratio = pfaData.realizedPfa(mainDetectors, p) / pfaData.pfaList(p);
    err = 2*pfaData.realizedPfaStdError(mainDetectors, p) / pfaData.pfaList(p);
    errorbar(ax, 1:numel(mainDetectors), ratio, err, 'o', 'LineWidth', 1.4, ...
        'MarkerFaceColor', [0.13 0.40 0.67], 'Color', [0.13 0.40 0.67]);
    yline(ax, 1, 'k--'); grid(ax, 'on');
    xlim(ax, [0.5 numel(mainDetectors)+0.5]); ylim(ax, [0 2]);
    set(ax, 'XTick', 1:numel(mainDetectors), 'XTickLabel', names(mainDetectors));
    xtickangle(ax, 20);
    ylabel(ax, 'Ölçülen Pfa / tasarım Pfa');
    title(ax, sprintf('Tasarım Pfa = %.0e', pfaData.pfaList(p)));
end
title(layout, 'Hedefsiz homojen gürültüde gerçekleşen Pfa (yeni veri, ± 2 standart hata)');
saveBoth(fig, figureDirs, 'mc_realizedPfa.png');

% ============ Figür 3: takas (OS'yi yükseltme kontrolü) ============
fig = figure('Color', 'w', 'Position', [100 50 1200 700], 'Theme', 'light');
layout = tiledlayout(fig, 2, 3, 'TileSpacing', 'compact');
for s = 1:numScenarios
    ax = nexttile(layout);
    hold(ax, 'on');
    loss = needed(s, :) - needed(s, 2);                   % OS'ye göre kayıp
    plot(ax, osAlarm, [0, loss(raiseIndex)], '-s', 'Color', [0.13 0.40 0.67], ...
        'LineWidth', 1.4, 'MarkerSize', 5);
    for d = [1 3 4 5]
        plot(ax, alarmMean(d, 2, 1), loss(d), 'o', 'Color', colors(d, :), ...
            'MarkerFaceColor', colors(d, :), 'MarkerSize', 8);
    end
    set(ax, 'XScale', 'log', 'XDir', 'reverse'); grid(ax, 'on');
    xlabel(ax, 'Kenar alarmı/CPI (CNR 20 dB), sağa az');
    ylabel(ax, 'OS''ye göre SNR kaybı (dB)');
    title(ax, scenarioNames(s));
    if s == 1
        legend(ax, ["OS + k dB (k = 0 ... 3)", names([1 3 4 5])], ...
            'Location', 'northwest', 'FontSize', 8);
    end
end
title(layout, 'OS eşiğini her yerde yükseltmek ile bulanık B: aynı alarm azalması hangi bedelle?');
saveBoth(fig, figureDirs, 'mc_tradeoff.png');
fprintf('\nFigürler kaydedildi.\n');

function [counts, trialsPerCpi] = cpiCounts(result, s)
% Senaryo için CPI başına tespit sayıları: [CPI x dedektör x SNR]
if s <= 3
    counts = squeeze(result.pdCpi(:, s, :, :));
    trialsPerCpi = result.trialsPerCpi;
else
    c = s - 3;
    rows = result.edgeHitMask & result.edgeCnrIndex == c;
    counts = result.edgeHitCpi(rows, :, :);
    trialsPerCpi = 64;
end
end

function value = snrAtPd(snr, pd, level)
% Eğrinin verilen Pd düzeyini ilk geçtiği SNR (doğrusal aradeğerleme)
index = find(pd >= level, 1);
if isempty(index) || index == 1
    value = NaN;
else
    value = interp1(pd(index-1:index), snr(index-1:index), level);
end
end

function saveBoth(fig, directories, name)
for k = 1:numel(directories)
    exportgraphics(fig, fullfile(directories{k}, name), 'Resolution', 300);
end
end
