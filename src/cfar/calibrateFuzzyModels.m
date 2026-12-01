function result = calibrateFuzzyModels(models, pfaTarget, opts)
%CALIBRATEFUZZYMODELS Bulanık CFAR modellerini kalibre eder ve doğrular.
%   result = calibrateFuzzyModels(models, pfaTarget, Name=Value)
%
%   Giriş:
%       models          - fuzzyCfarModel çıktılarından oluşan hücre dizisi
%       pfaTarget       - hedef Pfa değerleri (satır vektörü)
%       numCalibration  - kalibrasyondaki CPI sayısı (varsayılan 2000)
%       numValidation   - doğrulamadaki CPI sayısı (varsayılan 1000)
%       calibrationSeed - varsayılan 3001 (exp03 ile aynı veri)
%       validationSeed  - varsayılan 4001
%   Çıkış:
%       result - struct:
%           factor             [model x Pfa] eşik çarpanı
%           validationPfa      [model x Pfa] bağımsız veride ölçülen Pfa
%           validationStdError [model x Pfa] CPI'lar üzerinden standart hata
%           window, rank, pfaTarget, tohumlar ve CPI sayıları
%
%   Veri, tam sinyal zincirinden geçen hedefsiz AWGN'dir (1-D pencere).

arguments
    models (1,:) cell
    pfaTarget (1,:) double
    opts.numCalibration (1,1) double {mustBeInteger, mustBePositive} = 2000
    opts.numValidation (1,1) double {mustBeInteger, mustBePositive} = 1000
    opts.calibrationSeed (1,1) double = 3001
    opts.validationSeed (1,1) double = 4001
end

params = radarParams();
config = cfarConfig();
window = config.windows(1);                 % 1-D
rank = round(config.rankFraction * 2 * window.numTrain);
numModels = numel(models);
numPfa = numel(pfaTarget);

fprintf('Kalibrasyon: %d CPI\n', opts.numCalibration);
rng(opts.calibrationSeed, 'twister');
sample = @(m) modelStatistics(noiseOnlyPower(params), window, rank, ...
    models, pfaTarget);
factors = calibrateThresholdFactor(sample, opts.numCalibration, pfaTarget);

% Sütun düzeni: (model, Pfa) = (1,1) (1,2) (2,1) ...; her sütun kendi
% Pfa'sındaki çarpanıyla kullanılır.
factor = zeros(numModels, numPfa);
for t = 1:numModels
    for p = 1:numPfa
        factor(t, p) = factors((t-1)*numPfa + p, p);
    end
end

fprintf('Doğrulama: %d CPI\n', opts.numValidation);
rng(opts.validationSeed, 'twister');
alarms = zeros(numModels, numPfa, opts.numValidation);
for m = 1:opts.numValidation
    statistics = modelStatistics(noiseOnlyPower(params), window, rank, ...
        models, pfaTarget);
    for t = 1:numModels
        for p = 1:numPfa
            column = (t-1)*numPfa + p;
            alarms(t, p, m) = sum(statistics(:, column) > factor(t, p));
        end
    end
    testedPerCpi = size(statistics, 1);
end
cells = testedPerCpi * opts.numValidation;

result = struct('factor', factor, ...
    'validationPfa', sum(alarms, 3) / cells, ...
    'validationStdError', std(alarms, 0, 3) * sqrt(opts.numValidation) / cells, ...
    'window', window, 'rank', rank, 'pfaTarget', pfaTarget, ...
    'calibrationSeed', opts.calibrationSeed, ...
    'validationSeed', opts.validationSeed, ...
    'numCalibration', opts.numCalibration, ...
    'numValidation', opts.numValidation);
end

function statistics = modelStatistics(power, window, rank, models, pfaTarget)
% [hücre x (model*Pfa)] test istatistiği: güç / bulanık eşik tabanı
[training, cutIndex] = cfarTrainingCells(power, window.numTrain, ...
    window.numGuard);
numPfa = numel(pfaTarget);
statistics = zeros(numel(cutIndex), numel(models)*numPfa);
for t = 1:numel(models)
    base = fuzzyThresholdBase(training, rank, pfaTarget, models{t});
    statistics(:, (t-1)*numPfa + (1:numPfa)) = power(cutIndex) ./ base;
end
end
