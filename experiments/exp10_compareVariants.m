%EXP10_COMPAREVARIANTS Durulaştırma ve Sugeno: performans ve süre.
%   CA, OS ve altı bulanık sürüm kalibre eşiklerle (tasarım Pfa = 1e-6)
%   evaluateDetectors senaryolarında denenir; ayrıca evalfis süresi ve
%   tablo (lookup) yaklaşımının doğruluğu ölçülür.
%   Tohum exp08 ile aynıdır (9001): CA, OS ve Mamdani centroid sonuçları
%   exp08 ile aynı çıkmalıdır (ortak koda taşımanın denetimi). Sürümler
%   sonuç görülmeden belirlenmiştir ve bu sonuçlara göre tasarım
%   değiştirilmeyecektir.
%   Önce exp03 ve exp09 çalıştırılmalıdır. Figür: plot10_compareVariants
%
%   Koşudan ÖNCE yazılan beklenti (Mamdani centroid'e göre):
%     - Sugeno ve bisector: Pd=0.5 SNR farkı en çok 0.3 dB. Sistemler yalnız
%       geçiş bölgelerinde ayrışıyor.
%     - MOM: karar neredeyse 0/3 dB arasında anahtarlanır; fark en çok
%       0.5 dB.
%     - LOM ve SOM: mutlak değere dayalı seçim yüzeyi düzensizleştirir;
%       LOM'da en az bir senaryoda 0.3 dB'den büyük fark olabilir. Yön
%       konusunda tahmin yok.
%     - evalfis süresi: Sugeno, Mamdani'den belirgin hızlı.

if ~exist('numCpiPd', 'var')
    numCpiPd = 150;
end
if ~exist('numCpiEdge', 'var')
    numCpiEdge = 1500;
end
projectRoot = fileparts(fileparts(mfilename('fullpath')));
resultsDir = fullfile(projectRoot, 'results');
classic = load(fullfile(resultsDir, 'exp03_calibration.mat'));
variants = load(fullfile(resultsDir, 'exp09_variantCalibration.mat'));

config = cfarConfig();
window = config.windows(1);
rank = round(config.rankFraction * 2 * window.numTrain);
designPfa = 1e-6;
seed = 9001;

[systems, variantNames] = cfarVariants();
assert(isequal(variantNames, variants.variantNames), ...
    'Sürüm listesi kalibrasyondakinden farklı; exp09 yeniden çalıştırılmalı.');
models = cellfun(@fuzzyCfarModel, systems, 'UniformOutput', false);
pickClassic = classic.pfaTarget == designPfa;
classicFactor = [classic.calibratedFactor(1, 1, pickClassic), ...
    classic.calibratedFactor(1, 2, pickClassic)];
variantFactor = variants.calibration.factor(:, ...
    variants.calibration.pfaTarget == designPfa).';
factors = [classicFactor, variantFactor];
detectorNames = ["CA", "OS", variantNames];

% --- Hesaplama süresi ve tablo doğruluğu ---
rng(11001, 'twister');
power = noiseOnlyPower(radarParams());
training = cfarTrainingCells(power, window.numTrain, window.numGuard);
features = cfarFeatures(training, rank);
numTimed = 20000;
% Yarısı gerçekçi gürültü ölçümleri, yarısı geçiş bölgelerini tarayan noktalar
timedPoints = [features.halfRatioDb(1:numTimed/2), ...
    features.normVariance(1:numTimed/2); ...
    8*rand(numTimed/2, 1), 7*rand(numTimed/2, 1)];
timedPoints = min(timedPoints, models{1}.upperLimit);
numRepeats = 7;
evalTime = zeros(numel(systems), 1);
lookupError = zeros(numel(systems), 2);     % [en büyük, > 0.05 dB oranı]
for k = 1:numel(systems)
    evalfis(systems{k}, timedPoints);       % ısınma
    durations = zeros(numRepeats, 1);
    for r = 1:numRepeats
        timer = tic;
        exact = evalfis(systems{k}, timedPoints);
        durations(r) = toc(timer);
    end
    evalTime(k) = median(durations) / numTimed;
    fast = models{k}.lookup(timedPoints(:, 1), timedPoints(:, 2));
    difference = abs(fast - exact);
    lookupError(k, :) = [max(difference), mean(difference > 0.05)];
    fprintf('%-18s evalfis %.2f us/hücre, tablo farkı en çok %.3f dB, >0.05 dB oranı %.4f\n', ...
        variantNames(k), 1e6*evalTime(k), lookupError(k, 1), lookupError(k, 2));
end

% --- Performans ---
thresholdFcn = @(training) variantThresholds(training, rank, designPfa, ...
    models) .* factors;
result = evaluateDetectors(thresholdFcn, numel(detectorNames), seed=seed, ...
    numCpiPd=numCpiPd, numCpiEdge=numCpiEdge);

resultFile = fullfile(resultsDir, 'exp10_compareVariants.mat');
save(resultFile, 'result', 'detectorNames', 'variantNames', 'factors', ...
    'designPfa', 'evalTime', 'lookupError', 'numTimed', 'numRepeats');
fprintf('Sonuçlar kaydedildi: %s\n', resultFile);

function bases = variantThresholds(training, rank, pfa, models)
% [numCut x (2 + sürüm)] kalibrasyonsuz eşik tabanları: CA, OS, sürümler
ordered = sort(training, 2);
bases = zeros(size(training, 1), 2 + numel(models));
bases(:, 1) = mean(training, 2);
bases(:, 2) = ordered(:, rank);
for k = 1:numel(models)
    bases(:, 2 + k) = fuzzyThresholdBase(training, rank, pfa, models{k});
end
end
