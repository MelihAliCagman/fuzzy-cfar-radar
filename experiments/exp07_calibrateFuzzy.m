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
if ~exist('pfaTarget', 'var')
    pfaTarget = [1e-4 1e-6];
end
% "correctionV1": düzeltme sürümünün ilk kural tabanı (karşılaştırma için)
outputTypes = ["weight", "correction", "correctionV1"];
models = {fuzzyCfarModel(buildMamdaniCfar("weight")), ...
          fuzzyCfarModel(buildMamdaniCfar("correction")), ...
          fuzzyCfarModel(buildMamdaniCfar("correction", revision=1))};

calibration = calibrateFuzzyModels(models, pfaTarget, ...
    numCalibration=numCalibration, numValidation=numValidation);
fuzzyFactor = calibration.factor;
validationPfa = calibration.validationPfa;
validationStdError = calibration.validationStdError;

for t = 1:numel(outputTypes)
    for p = 1:numel(pfaTarget)
        fprintf('%-12s Pfa %.0e: çarpan %.4f (%+.2f dB), doğrulama ölçülen/hedef %.2f ± %.2f\n', ...
            outputTypes(t), pfaTarget(p), fuzzyFactor(t, p), ...
            10*log10(fuzzyFactor(t, p)), validationPfa(t, p)/pfaTarget(p), ...
            2*validationStdError(t, p)/pfaTarget(p));
    end
end

resultsDir = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'results');
resultFile = fullfile(resultsDir, 'exp07_fuzzyCalibration.mat');
save(resultFile, 'calibration', 'pfaTarget', 'outputTypes', ...
    'fuzzyFactor', 'validationPfa', 'validationStdError');
fprintf('Sonuçlar kaydedildi: %s\n', resultFile);
