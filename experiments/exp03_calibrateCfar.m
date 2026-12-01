%EXP03_CALIBRATECFAR CA/OS eşik çarpanlarının kalibrasyonu ve doğrulaması.
%   Tam sinyal zincirinden geçen hedefsiz AWGN verisiyle, cfarConfig
%   pencerelerinde her dedektörün eşik çarpanı hedef Pfa'ya ayarlanır.
%   Ardından ayarda KULLANILMAYAN bağımsız veriyle (farklı tohum)
%   gerçekleşen Pfa ölçülür. Sonuçlar results/exp03_calibration.mat
%   dosyasına kaydedilir; sonraki deneyler çarpanları buradan okur.
%   Tablo ve figür için: plot03_calibrateCfar
%   numCalibration / numValidation önceden tanımlanırsa kısa deneme yapılır.
%   Önce repo kökünde "startup" çalıştırılmalıdır.

if ~exist('numCalibration', 'var')
    numCalibration = 2000;
end
if ~exist('numValidation', 'var')
    numValidation = 1000;
end
params = radarParams();
config = cfarConfig();
calibrationSeed = 3001;
validationSeed = 4001;
if ~exist('pfaTarget', 'var')
    pfaTarget = [1e-3 1e-4 1e-5 1e-6];
end
detectors = ["CA", "OS"];
numWindows = numel(config.windows);
numDetectors = numel(detectors);
numPfa = numel(pfaTarget);

% Sütun sırası: (1-D CA, 1-D OS, 2-D CA, 2-D OS). Pencere boyutları farklı
% olduğundan her pencere ayrı kalibre edilir.
analyticFactor = zeros(numWindows, numDetectors, numPfa);
calibratedFactor = zeros(numWindows, numDetectors, numPfa);
calibrationCells = zeros(numWindows, 1);
for w = 1:numWindows
    window = config.windows(w);
    fprintf('Kalibrasyon: %s pencere, %d CPI\n', window.name, numCalibration);
    rng(calibrationSeed, 'twister');   % iki pencere aynı veriyi görür
    sample = @(m) cfarStatistics(noiseOnlyPower(params), window, ...
        config.rankFraction);
    [factor, info] = calibrateThresholdFactor(sample, numCalibration, ...
        pfaTarget);
    calibratedFactor(w, :, :) = factor;
    calibrationCells(w) = info.totalCells;

    [~, cellInfo] = cfarStatistics(noiseOnlyPower(params), window, ...
        config.rankFraction);
    analyticFactor(w, 1, :) = caThresholdFactor(cellInfo.numCells, pfaTarget);
    analyticFactor(w, 2, :) = osThresholdFactor(cellInfo.numCells, ...
        cellInfo.rank, pfaTarget);
end

% Bağımsız veriyle doğrulama: analitik ve kalibre çarpanlar birlikte
alarms = zeros(numWindows, numDetectors, numPfa, 2, numValidation);
validationCells = zeros(numWindows, 1);
rng(validationSeed, 'twister');
fprintf('Doğrulama: %d CPI\n', numValidation);
for m = 1:numValidation
    power = noiseOnlyPower(params);
    for w = 1:numWindows
        statistics = cfarStatistics(power, config.windows(w), ...
            config.rankFraction);
        validationCells(w) = size(statistics, 1) * numValidation;
        for d = 1:numDetectors
            factors = [squeeze(analyticFactor(w, d, :)).'; ...
                       squeeze(calibratedFactor(w, d, :)).'];
            for kind = 1:2
                alarms(w, d, :, kind, m) = ...
                    sum(statistics(:, d) > factors(kind, :), 1);
            end
        end
    end
    if mod(m, 100) == 0
        fprintf('  doğrulama %d/%d\n', m, numValidation);
    end
end

% Son boyutlar: [pencere, dedektör, Pfa, tür (1: analitik, 2: kalibre)]
validationPfa = sum(alarms, 5) ./ validationCells;
validationStdError = std(alarms, 0, 5) * sqrt(numValidation) ./ validationCells;

resultsDir = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'results');
if ~isfolder(resultsDir)
    mkdir(resultsDir);
end
resultFile = fullfile(resultsDir, 'exp03_calibration.mat');
save(resultFile, 'params', 'config', 'calibrationSeed', 'validationSeed', ...
    'numCalibration', 'numValidation', 'pfaTarget', 'detectors', ...
    'analyticFactor', 'calibratedFactor', 'calibrationCells', ...
    'validationCells', 'validationPfa', 'validationStdError');
fprintf('Sonuçlar kaydedildi: %s\n', resultFile);

function [statistics, cellInfo] = cfarStatistics(power, window, rankFraction)
% [hücre x 2] test istatistiği (güç / gürültü kestirimi): sütunlar CA, OS
args = {'numTrain', window.numTrain, 'numGuard', window.numGuard};
[~, ~, caInfo] = caCfar(power, 1e-3, args{:});
[~, ~, osInfo] = osCfar(power, 1e-3, args{:}, rankFraction=rankFraction);
tested = ~isnan(caInfo.noiseEstimate);
statistics = [power(tested) ./ caInfo.noiseEstimate(tested), ...
              power(tested) ./ osInfo.noiseEstimate(tested)];
cellInfo = struct('numCells', osInfo.numCells, 'rank', osInfo.rank);
end
