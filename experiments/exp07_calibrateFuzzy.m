%EXP07_CALIBRATEFUZZY Bulanık CFAR çıkış seçeneklerini kalibre eder.
%   exp03 ile aynı yöntem: tam sinyal zincirinden geçen hedefsiz AWGN ile
%   eşik çarpanı hedef Pfa'ya ayarlanır, ayarda kullanılmayan veriyle
%   doğrulanır. Sonuç results/exp07_fuzzyCalibration.mat dosyasına yazılır.
%   Önce repo kökünde "startup" çalıştırılmalıdır.

if ~exist('numCalibration', 'var')
    numCalibration = 2000;
end
if ~exist('numValidation', 'var')
    numValidation = 1000;
end
params = radarParams();
config = cfarConfig();
window = config.windows(1);                 % 1-D
rank = round(config.rankFraction * 2 * window.numTrain);
calibrationSeed = 3001;                     % exp03 ile aynı veri
validationSeed = 4001;
if ~exist('pfaTarget', 'var')
    pfaTarget = [1e-4 1e-6];
end
% "correctionV1": düzeltme sürümünün ilk kural tabanı (karşılaştırma için)
outputTypes = ["weight", "correction", "correctionV1"];

models = {fuzzyCfarModel(buildMamdaniCfar("weight")), ...
          fuzzyCfarModel(buildMamdaniCfar("correction")), ...
          fuzzyCfarModel(buildMamdaniCfar("correction", revision=1))};

fprintf('Kalibrasyon: %d CPI\n', numCalibration);
rng(calibrationSeed, 'twister');
sample = @(m) fuzzyStatistics(noiseOnlyPower(params), window, rank, ...
    models, pfaTarget);
factors = calibrateThresholdFactor(sample, numCalibration, pfaTarget);

% Sütun düzeni: (tür, Pfa) = (1,1) (1,2) (2,1) ...; her sütun kendi
% Pfa'sındaki çarpanıyla kullanılır.
numPfa = numel(pfaTarget);
fuzzyFactor = zeros(numel(outputTypes), numPfa);
for t = 1:numel(outputTypes)
    for p = 1:numPfa
        fuzzyFactor(t, p) = factors((t-1)*numPfa + p, p);
    end
end

fprintf('Doğrulama: %d CPI\n', numValidation);
rng(validationSeed, 'twister');
alarms = zeros(numel(outputTypes), numPfa, numValidation);
for m = 1:numValidation
    statistics = fuzzyStatistics(noiseOnlyPower(params), window, rank, ...
        models, pfaTarget);
    for t = 1:numel(outputTypes)
        for p = 1:numPfa
            column = (t-1)*numPfa + p;
            alarms(t, p, m) = sum(statistics(:, column) > fuzzyFactor(t, p));
        end
    end
    testedPerCpi = size(statistics, 1);
end
cells = testedPerCpi * numValidation;
validationPfa = sum(alarms, 3) / cells;
validationStdError = std(alarms, 0, 3) * sqrt(numValidation) / cells;

for t = 1:numel(outputTypes)
    for p = 1:numPfa
        fprintf('%-12s Pfa %.0e: çarpan %.4f (%+.2f dB), doğrulama ölçülen/hedef %.2f ± %.2f\n', ...
            outputTypes(t), pfaTarget(p), fuzzyFactor(t, p), ...
            10*log10(fuzzyFactor(t, p)), validationPfa(t, p)/pfaTarget(p), ...
            2*validationStdError(t, p)/pfaTarget(p));
    end
end

resultsDir = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'results');
resultFile = fullfile(resultsDir, 'exp07_fuzzyCalibration.mat');
save(resultFile, 'window', 'rank', 'calibrationSeed', 'validationSeed', ...
    'numCalibration', 'numValidation', 'pfaTarget', 'outputTypes', ...
    'fuzzyFactor', 'validationPfa', 'validationStdError');
fprintf('Sonuçlar kaydedildi: %s\n', resultFile);

function statistics = fuzzyStatistics(power, window, rank, models, pfaTarget)
% [hücre x (tür*Pfa)] test istatistiği: güç / bulanık eşik tabanı
[training, cutIndex] = cfarTrainingCells(power, window.numTrain, ...
    window.numGuard);
statistics = zeros(numel(cutIndex), numel(models)*numel(pfaTarget));
numPfa = numel(pfaTarget);
for t = 1:numel(models)
    base = fuzzyThresholdBase(training, rank, pfaTarget, models{t});
    statistics(:, (t-1)*numPfa + (1:numPfa)) = power(cutIndex) ./ base;
end
end
