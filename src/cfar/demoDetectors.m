function detectors = demoDetectors()
%DEMODETECTORS Demo için beş dedektörü (CA, OS, A, B Mamdani, B Sugeno) kurar.
%   detectors = demoDetectors()
%
%   Çıkış:
%       detectors - struct:
%           names       1x5 dedektör adları
%           factors     1x5 kalibrasyon çarpanları (fis/demoFactors.mat)
%           rank, window  1-D pencere ayarları
%           thresholds  @(training) -> [threshold, fisOutput]
%                       threshold  [numCut x 5] eşikler (çarpan dahil)
%                       fisOutput  [numCut x 3] bulanık çıkışlar (A: w,
%                                  B Mamdani: dB, B Sugeno: dB)
%
%   Çarpanlar fis/demoFactors.mat dosyasından okunur; yoksa önce
%   buildDemoFactors çalıştırılmalıdır (exp03, exp07 ve exp09 gerekir).

factorFile = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), ...
    'fis', 'demoFactors.mat');
if ~isfile(factorFile)
    error('demoDetectors:missingFactors', ...
        'fis/demoFactors.mat yok. Önce buildDemoFactors çalıştırın.');
end
loaded = load(factorFile);
factors = loaded.factors;

[systems, variantNames] = cfarVariants();
models = {fuzzyCfarModel(buildMamdaniCfar("weight")), ...
    fuzzyCfarModel(systems{variantNames == "Mamdani centroid"}), ...
    fuzzyCfarModel(systems{variantNames == "Sugeno"})};
rank = factors.rank;
value = factors.value;

detectors = struct('names', factors.names, 'factors', value, 'rank', rank, ...
    'window', factors.window, 'pfa', factors.pfa, ...
    'thresholds', @(training) thresholdsFor(training, rank, factors.pfa, ...
        models, value));
end

function [threshold, fisOutput] = thresholdsFor(training, rank, pfa, models, value)
ordered = sort(training, 2);
base = zeros(size(training, 1), 5);
fisOutput = zeros(size(training, 1), 3);
base(:, 1) = mean(training, 2);
base(:, 2) = ordered(:, rank);
for k = 1:3
    [base(:, 2 + k), fisOutput(:, k)] = fuzzyThresholdBase(training, rank, pfa, models{k});
end
threshold = base .* value;
end
