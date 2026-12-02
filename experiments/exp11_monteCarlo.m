%EXP11_MONTECARLO Kesin Monte Carlo karşılaştırması.
%   CA, OS, Bulanık A (ağırlık), Bulanık B (Mamdani centroid) ve Bulanık B
%   (Sugeno), ayrıca "OS + k dB" kontrol dedektörleri, daha önce hiç
%   kullanılmamış tohumlarla ve çok sayıda denemeyle karşılaştırılır. Bu
%   sonuçlara bakılarak tasarım değiştirilmeyecektir.
%
%   Aşama 1: gerçekleşen Pfa (hedefsiz homojen gürültü, tasarım 1e-4 ve 1e-6)
%   Aşama 2: Pd-SNR eğrileri ve clutter kenarında yanlış alarm sayısı
%   Çarpanlar önceki deneylerden alınır (exp03, exp07, exp09); bu deneyin
%   verisinde ayarlanmaz. Kontrol dedektörleri OS çarpanını +k dB yükseltir.
%   Önce exp03, exp07 ve exp09 çalıştırılmalıdır. Figür: plot11_monteCarlo
%
%   Koşudan ÖNCE yazılan beklentiler:
%     1) Gerçekleşen Pfa: kalibre dedektörlerin (CA, OS, A, B Mamdani, B
%        Sugeno) ölçülen / hedef oranı 10^-6 için 0.8-1.25 aralığında,
%        10^-4 için 0.95-1.05 aralığında.
%     2) Pd: CA, OS, B ve A'nın Pd = 0.5 için gereken SNR değerleri exp10'daki
%        değerlerle 0.3 dB içinde uyuşur; B ile Sugeno arasında en çok 0.15 dB
%        fark olur.
%     3) Sıralama aynı kalır: karışan hedefte CA en kötü, kenar yakınında B en
%        kötü; kenarda yanlış alarmda B en düşük.
%     4) Kontrol (belirsiz, kararı sonuç belirleyecek): B, kenar alarmını
%        OS'ye göre ~7 kat azaltıyor. OS'yi her yerde yükseltmenin aynı
%        azalmayı hangi bedelle sağlayacağını BİLMİYORUM. B'nin ölçüt:
%        kenar alarmı B'ye eşit olan OS+k noktasında, yalnız gürültü ve
%        karışan hedef senaryolarında B'nin SNR kaybı OS+k'den küçükse B bu
%        kontrolü geçer. Geçmezse raporda bu bulgu belirtilir.

if ~exist('numCpiPd', 'var')
    numCpiPd = 400;
end
if ~exist('numCpiEdge', 'var')
    numCpiEdge = 4000;
end
if ~exist('numCpiPfa', 'var')
    numCpiPfa = 2000;
end
evaluationSeed = 12001;
pfaSeed = 13001;
snrDb = 5:2.5:45;
raiseDb = [0.5 1 1.5 2 3];

projectRoot = fileparts(fileparts(mfilename('fullpath')));
resultsDir = fullfile(projectRoot, 'results');
classic = load(fullfile(resultsDir, 'exp03_calibration.mat'));
weightCal = load(fullfile(resultsDir, 'exp07_fuzzyCalibration.mat'));
variants = load(fullfile(resultsDir, 'exp09_variantCalibration.mat'));

config = cfarConfig();
window = config.windows(1);
rank = round(config.rankFraction * 2 * window.numTrain);
params = radarParams();
pfaList = [1e-4 1e-6];

[systems, variantNames] = cfarVariants();
centroidModel = fuzzyCfarModel(systems{variantNames == "Mamdani centroid"});
sugenoModel = fuzzyCfarModel(systems{variantNames == "Sugeno"});
weightModel = fuzzyCfarModel(buildMamdaniCfar("weight"));
models = {weightModel, centroidModel, sugenoModel};

% --- Çarpanlar: [dedektör x Pfa]; dedektörler: CA, OS, A, B Mamdani, B Sugeno
factorBase = zeros(5, numel(pfaList));
for p = 1:numel(pfaList)
    pickClassic = classic.pfaTarget == pfaList(p);
    pickWeight = weightCal.pfaTarget == pfaList(p);
    pickVariant = variants.calibration.pfaTarget == pfaList(p);
    factorBase(:, p) = [classic.calibratedFactor(1, 1, pickClassic); ...
        classic.calibratedFactor(1, 2, pickClassic); ...
        weightCal.fuzzyFactor(weightCal.outputTypes == "weight", pickWeight); ...
        variants.calibration.factor(variantNames == "Mamdani centroid", pickVariant); ...
        variants.calibration.factor(variantNames == "Sugeno", pickVariant)];
end
raiseFactor = factorBase(2, :) .* 10.^(raiseDb(:)/10);        % [k x Pfa]
factor = [factorBase; raiseFactor];                           % [10 x Pfa]
detectorNames = ["CA", "OS", "Bulanık A (ağırlık)", ...
    "Bulanık B (Mamdani)", "Bulanık B (Sugeno)", ...
    "OS + " + string(raiseDb) + " dB"];
numDetectors = numel(detectorNames);

% --- Aşama 1: gerçekleşen Pfa ---
fprintf('Aşama 1: gerçekleşen Pfa, %d CPI\n', numCpiPfa);
rng(pfaSeed, 'twister');
pfaAlarms = zeros(numCpiPfa, numDetectors, numel(pfaList));
for m = 1:numCpiPfa
    power = noiseOnlyPower(params);
    [training, cutIndex] = cfarTrainingCells(power, window.numTrain, window.numGuard);
    cut = power(cutIndex);
    ordered = sort(training, 2);
    bases = cell(1, numel(pfaList));
    for p = 1:numel(pfaList)
        thresholdBase = zeros(numel(cutIndex), 5);
        thresholdBase(:, 1) = mean(training, 2);
        thresholdBase(:, 2) = ordered(:, rank);
        for k = 1:3
            thresholdBase(:, 2 + k) = fuzzyThresholdBase(training, rank, ...
                pfaList(p), models{k});
        end
        thresholdBase = [thresholdBase, repmat(thresholdBase(:, 2), 1, numel(raiseDb))]; %#ok<AGROW>
        bases{p} = thresholdBase;
        pfaAlarms(m, :, p) = sum(cut > thresholdBase .* factor(:, p).', 1);
    end
    if mod(m, 250) == 0
        fprintf('  %d/%d\n', m, numCpiPfa);
    end
end
cellsPerCpi = numel(cutIndex);
realizedPfa = squeeze(sum(pfaAlarms, 1)) / (cellsPerCpi * numCpiPfa);
realizedPfaStdError = squeeze(std(pfaAlarms, 0, 1)) * sqrt(numCpiPfa) ...
    / (cellsPerCpi * numCpiPfa);
partialFile = fullfile(resultsDir, 'exp11_realizedPfa.mat');
save(partialFile, 'realizedPfa', 'realizedPfaStdError', 'pfaAlarms', ...
    'cellsPerCpi', 'pfaList', 'detectorNames', 'factor', 'pfaSeed', 'numCpiPfa');
fprintf('Gerçekleşen Pfa (ölçülen / hedef), 1e-4 | 1e-6\n');
for d = 1:numDetectors
    fprintf('  %-22s %6.2f | %6.2f\n', detectorNames(d), ...
        realizedPfa(d, 1)/pfaList(1), realizedPfa(d, 2)/pfaList(2));
end

% --- Aşama 2: Pd ve kenar ---
designColumn = find(pfaList == 1e-6);
thresholdFcn = @(training) designThresholds(training, rank, 1e-6, models, ...
    numel(raiseDb)) .* factor(:, designColumn).';
result = evaluateDetectors(thresholdFcn, numDetectors, seed=evaluationSeed, ...
    numCpiPd=numCpiPd, numCpiEdge=numCpiEdge, snrDb=snrDb);

resultFile = fullfile(resultsDir, 'exp11_monteCarlo.mat');
save(resultFile, 'result', 'detectorNames', 'factor', 'pfaList', 'raiseDb', ...
    'evaluationSeed', 'numCpiPd', 'numCpiEdge');
fprintf('Sonuçlar kaydedildi: %s\n', resultFile);

function bases = designThresholds(training, rank, pfa, models, numRaise)
% [numCut x 5 + numRaise] kalibrasyonsuz eşik tabanları
ordered = sort(training, 2);
bases = zeros(size(training, 1), 5 + numRaise);
bases(:, 1) = mean(training, 2);
bases(:, 2) = ordered(:, rank);
for k = 1:3
    bases(:, 2 + k) = fuzzyThresholdBase(training, rank, pfa, models{k});
end
bases(:, 6:end) = repmat(bases(:, 2), 1, numRaise);
end
