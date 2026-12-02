function factors = buildDemoFactors()
%BUILDDEMOFACTORS Demo için kalibrasyon çarpanlarını fis/demoFactors.mat'a yazar.
%   factors = buildDemoFactors()
%
%   Çıkış:
%       factors - struct: names (1x5), value (1x5), pfa, rank, window,
%                 source (hangi sonuç dosyalarından geldiği)
%
%   results/ klasörü git'e girmediği için kalibrasyon çarpanları (1-D,
%   N = 32, tasarım Pfa = 1e-6) küçük bir dosyaya kopyalanır. Önce exp03,
%   exp07 ve exp09 çalıştırılmış olmalıdır. Dedektör sırası: CA, OS,
%   Bulanık A (ağırlık), Bulanık B (Mamdani), Bulanık B (Sugeno).

projectRoot = fileparts(fileparts(mfilename('fullpath')));
resultsDir = fullfile(projectRoot, 'results');
classic = load(fullfile(resultsDir, 'exp03_calibration.mat'));
weightCal = load(fullfile(resultsDir, 'exp07_fuzzyCalibration.mat'));
variants = load(fullfile(resultsDir, 'exp09_variantCalibration.mat'));

pfa = 1e-6;
pickClassic = classic.pfaTarget == pfa;
pickWeight = weightCal.pfaTarget == pfa;
pickVariant = variants.calibration.pfaTarget == pfa;

value = [classic.calibratedFactor(1, 1, pickClassic), ...
    classic.calibratedFactor(1, 2, pickClassic), ...
    weightCal.fuzzyFactor(weightCal.outputTypes == "weight", pickWeight), ...
    variants.calibration.factor(variants.variantNames == "Mamdani centroid", pickVariant), ...
    variants.calibration.factor(variants.variantNames == "Sugeno", pickVariant)];

config = cfarConfig();
window = config.windows(1);
factors = struct( ...
    'names', ["CA", "OS", "Bulanık A (ağırlık)", "Bulanık B (Mamdani)", "Bulanık B (Sugeno)"], ...
    'value', value, 'pfa', pfa, ...
    'rank', round(config.rankFraction * 2 * window.numTrain), ...
    'window', window, ...
    'source', "exp03_calibration, exp07_fuzzyCalibration, exp09_variantCalibration");
save(fullfile(projectRoot, 'fis', 'demoFactors.mat'), 'factors');
fprintf('Yazıldı: fis/demoFactors.mat\n');
fprintf('  %-22s %.4f\n', [factors.names; factors.value]);
end
