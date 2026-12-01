%EXP04_FUZZYINPUTS Aday bulanık girişlerin ortamlara göre dağılımı.
%   1-D CFAR eğitim penceresinden hesaplanan aday ölçüleri (cfarFeatures)
%   şu ortamlarda toplar ve results/exp04_fuzzyInputs.mat dosyasına
%   kaydeder:
%     1) homojen gürültü
%     2) clutter kenarı yakını, test hücresi gürültü tarafında
%     3) clutter kenarı yakını, test hücresi clutter tarafında
%     4) eğitim penceresinde 1 güçlü hedef
%     5) eğitim penceresinde 2 güçlü hedef
%   Veri tam sinyal zincirinden geçer. Her Doppler sütunu ayrı bir deneme
%   olsun diye kenar senaryosunda clutter darbeler arası bağımsızdır; hedef
%   senaryolarında sıkıştırılmış hedef yanıtı (yan lobları ile) haritaya
%   sütun başına rastgele fazla eklenir.
%   Figür ve tablo için: plot04_fuzzyInputs
%   Önce repo kökünde "startup" çalıştırılmalıdır.

params = radarParams();
config = cfarConfig();
window = config.windows(1);             % 1-D
numCpi = 100;
seed = 5001;
clutterCnrDb = [10 20];                 % kenar senaryosu seviyeleri
interfererInrDb = [15 30];              % harita üzerinde, gürültüye göre
halfSpan = window.numTrain + window.numGuard;
rank = round(config.rankFraction * 2 * window.numTrain);

scenarioNames = ["Homojen", "Kenar: gürültü tarafı", ...
    "Kenar: clutter tarafı", "1 karışan hedef", "2 karışan hedef"];
featureNames = ["halfRatioDb", "normVariance", "meanToOsDb", "maxHalfVar"];
collected = cell(numel(scenarioNames), 1);

% Sıkıştırılmış hedef yanıtı (tepe = 1)
pulse = lfmPulse(params);
response = conv(pulse, conj(flipud(pulse))) / numel(pulse);
responseLag = (-(numel(pulse)-1) : numel(pulse)-1).';

numRange = round(params.fs/params.PRF) - numel(pulse) + 1;
numCols = params.numPulses;
cutRowsHit = [250 700 1150 1600];       % yan loblar çakışmayacak aralık
edgeRow = 900;                          % son gürültü hücresi
rangeStep = params.c / (2*params.fs);

rng(seed, 'twister');
for m = 1:numCpi
    % --- homojen ---
    power = noiseOnlyPower(params);
    [training, cutIndex] = cfarTrainingCells(power, window.numTrain, ...
        window.numGuard);
    keep = randperm(numel(cutIndex), 2000);
    collected{1} = [collected{1}; featureMatrix(training(keep, :), rank, featureNames)];

    % --- clutter kenarı ---
    cnrDb = clutterCnrDb(mod(m, numel(clutterCnrDb)) + 1);
    clutter = struct('rangeInterval', [edgeRow*rangeStep, Inf], ...
        'cnrDb', cnrDb, 'velocityStd', Inf);
    rx = simulateEchoes(params, clutter=clutter);
    power = abs(rangeDoppler(pulseCompress(rx, params), params)).^2;
    [training, cutIndex] = cfarTrainingCells(power, window.numTrain, ...
        window.numGuard);
    [row, ~] = ind2sub(size(power), cutIndex);
    noiseSide = row <= edgeRow & row > edgeRow - halfSpan;
    clutterSide = row > edgeRow & row <= edgeRow + halfSpan;
    collected{2} = [collected{2}; featureMatrix(training(noiseSide, :), rank, featureNames)];
    collected{3} = [collected{3}; featureMatrix(training(clutterSide, :), rank, featureNames)];

    % --- karışan hedefler ---
    for numInterferers = 1:2
        map = rangeDoppler(pulseCompress(simulateEchoes(params), params), params);
        for row0 = cutRowsHit
            for col = 1:numCols
                % Eğitim hücrelerinde, birbirinden farklı konumlar
                offsets = zeros(1, numInterferers);
                while numel(unique(offsets)) < numInterferers || any(offsets == 0)
                    offsets = randi([window.numGuard+2, halfSpan], 1, numInterferers) ...
                        .* (2*randi([0 1], 1, numInterferers) - 1);
                end
                for q = 1:numInterferers
                    inrDb = interfererInrDb(1) + diff(interfererInrDb)*rand;
                    amplitude = 10^(inrDb/20) * exp(2j*pi*rand);
                    rows = row0 + offsets(q) + responseLag;
                    valid = rows >= 1 & rows <= numRange;
                    map(rows(valid), col) = map(rows(valid), col) ...
                        + amplitude * response(valid);
                end
            end
        end
        power = abs(map).^2;
        [training, cutIndex] = cfarTrainingCells(power, window.numTrain, ...
            window.numGuard);
        [row, ~] = ind2sub(size(power), cutIndex);
        isHitCut = ismember(row, cutRowsHit);
        s = 3 + numInterferers;
        collected{s} = [collected{s}; featureMatrix(training(isHitCut, :), rank, featureNames)];
    end

    if mod(m, 20) == 0
        fprintf('CPI %d/%d\n', m, numCpi);
    end
end

% Ayırt edicilik: AUC = rastgele bir senaryo örneğinin, rastgele bir
% homojen örnekten büyük olma olasılığı (0.5: ayırt edemiyor, 1: tam).
numFeatures = numel(featureNames);
quantileLevels = [0.05 0.25 0.5 0.75 0.95];
quantiles = zeros(numel(scenarioNames), numFeatures, numel(quantileLevels));
auc = zeros(numel(scenarioNames), numFeatures);
for s = 1:numel(scenarioNames)
    for f = 1:numFeatures
        quantiles(s, f, :) = quantile(collected{s}(:, f), quantileLevels);
        auc(s, f) = areaUnderCurve(collected{s}(:, f), collected{1}(:, f));
    end
end

% Figürler için senaryo başına en çok 20000 örnek sakla
samples = cell(size(collected));
for s = 1:numel(scenarioNames)
    count = size(collected{s}, 1);
    samples{s} = collected{s}(randperm(count, min(count, 20000)), :);
end
sampleCounts = cellfun(@(x) size(x, 1), collected);

resultsDir = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'results');
if ~isfolder(resultsDir)
    mkdir(resultsDir);
end
resultFile = fullfile(resultsDir, 'exp04_fuzzyInputs.mat');
save(resultFile, 'params', 'window', 'rank', 'seed', 'numCpi', ...
    'clutterCnrDb', 'interfererInrDb', 'scenarioNames', 'featureNames', ...
    'samples', 'sampleCounts', 'quantileLevels', 'quantiles', 'auc');
fprintf('Sonuçlar kaydedildi: %s\n', resultFile);

function values = featureMatrix(training, rank, names)
features = cfarFeatures(training, rank);
values = zeros(size(training, 1), numel(names));
for f = 1:numel(names)
    values(:, f) = features.(names(f));
end
end

function a = areaUnderCurve(positive, negative)
ranks = tiedrank([positive; negative]);
numPositive = numel(positive);
a = (sum(ranks(1:numPositive)) - numPositive*(numPositive+1)/2) ...
    / (numPositive * numel(negative));
end
