%EXP09_CALIBRATEVARIANTS Durulaştırma ve Sugeno sürümlerini kalibre eder.
%   Seçilen "correction" (B) tasarımının beş Mamdani durulaştırma sürümü ve
%   Sugeno sürümü ayrı ayrı kalibre edilir: her sürüm farklı bir karar
%   yüzeyi üretir, adil karşılaştırma için her birinin kendi çarpanı gerekir.
%   Veri ve tohumlar exp07 ile aynıdır; centroid çarpanı exp07'deki
%   "correction" çarpanıyla aynı çıkmalıdır.
%   Sonuç: results/exp09_variantCalibration.mat

if ~exist('numCalibration', 'var')
    numCalibration = 2000;
end
if ~exist('numValidation', 'var')
    numValidation = 1000;
end
if ~exist('pfaTarget', 'var')
    pfaTarget = [1e-4 1e-6];
end

[systems, variantNames] = cfarVariants();
models = cellfun(@fuzzyCfarModel, systems, 'UniformOutput', false);
calibration = calibrateFuzzyModels(models, pfaTarget, ...
    numCalibration=numCalibration, numValidation=numValidation);

for t = 1:numel(variantNames)
    for p = 1:numel(pfaTarget)
        fprintf('%-18s Pfa %.0e: çarpan %.4f (%+.2f dB), doğrulama ölçülen/hedef %.2f ± %.2f\n', ...
            variantNames(t), pfaTarget(p), calibration.factor(t, p), ...
            10*log10(calibration.factor(t, p)), ...
            calibration.validationPfa(t, p)/pfaTarget(p), ...
            2*calibration.validationStdError(t, p)/pfaTarget(p));
    end
end

resultsDir = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'results');
resultFile = fullfile(resultsDir, 'exp09_variantCalibration.mat');
save(resultFile, 'calibration', 'variantNames');
fprintf('Sonuçlar kaydedildi: %s\n', resultFile);
