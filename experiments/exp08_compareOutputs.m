%EXP08_COMPAREOUTPUTS İki bulanık çıkış seçeneğini CA ve OS ile karşılaştırır.
%   Dedektörler kalibre eşiklerle (tasarım Pfa = 1e-6) 1-D pencerede
%   evaluateDetectors senaryolarında denenir. Ölçütler sonuçlar görülmeden belirlenmiştir:
%     1) Homojen gürültüde Pd-SNR
%     2) Eğitim penceresinde 1 ve 2 karışan hedef varken Pd-SNR
%     3) Clutter kenarında hedefsiz yanlış alarm oranı (konuma göre)
%     4) Kenarın gürültü tarafında, kenar yakınında Pd-SNR
%   Bu deney çıkış seçimi içindir; kesin karşılaştırma ayrı tohumlu Monte
%   Carlo deneylerinde tekrarlanacaktır.
%   Önce exp03 ve exp07 çalıştırılmalıdır. Figür: plot08_compareOutputs
%
%   Deney geçmişi: ilk koşu (tohum 8001) B'nin 1. kural sürümüyle yapıldı.
%   Bu sonuçlara bakılarak homojen kural değiştirildi; bu yüzden 2. sürüm
%   yeni tohumla (9001) sınanır ve 1. sürüm aynı veride yanında koşturulur.
%
%   2. sürüm için koşudan ÖNCE yazılan beklenti (1. sürüme göre):
%     - Homojen: Pd=0.5 SNR'si en çok 0.3 dB değişir.
%     - Karışan hedef: yaklaşık 0.5-1.5 dB iyileşir.
%     - Kenar yakını: yaklaşık 1-2 dB iyileşir, ama OS'nin gerisinde kalır
%       (+3 dB kuralı duruyor).
%     - Clutter kenarında yanlış alarm artar, ama OS'nin altında kalır.
%     - 2. sürüm eşiği OS tabanının altına hiç indirmediği için Pd'de OS'yi
%       belirgin geçmesi beklenmez.

if ~exist('numCpiPd', 'var')
    numCpiPd = 150;
end
if ~exist('numCpiEdge', 'var')
    numCpiEdge = 1500;
end
projectRoot = fileparts(fileparts(mfilename('fullpath')));
resultsDir = fullfile(projectRoot, 'results');
classic = load(fullfile(resultsDir, 'exp03_calibration.mat'));
fuzzy = load(fullfile(resultsDir, 'exp07_fuzzyCalibration.mat'));

config = cfarConfig();
window = config.windows(1);
rank = round(config.rankFraction * 2 * window.numTrain);
if ~exist('designPfa', 'var')
    designPfa = 1e-6;
end
if ~exist('compareSeed', 'var')
    compareSeed = 9001;
end

detectorNames = ["CA", "OS", "Bulanık A (ağırlık)", ...
    "Bulanık B (düzeltme)", "B ilk sürüm"];
models = {fuzzyCfarModel(buildMamdaniCfar("weight")), ...
          fuzzyCfarModel(buildMamdaniCfar("correction")), ...
          fuzzyCfarModel(buildMamdaniCfar("correction", revision=1))};
pickClassic = classic.pfaTarget == designPfa;
pickFuzzy = fuzzy.pfaTarget == designPfa;
[~, fuzzyRow] = ismember(["weight", "correction", "correctionV1"], ...
    fuzzy.outputTypes);
factors = [classic.calibratedFactor(1, 1, pickClassic), ...
           classic.calibratedFactor(1, 2, pickClassic), ...
           fuzzy.fuzzyFactor(fuzzyRow, pickFuzzy).'];

thresholdFcn = @(training) outputThresholds(training, rank, designPfa, ...
    models) .* factors;
result = evaluateDetectors(thresholdFcn, numel(detectorNames), ...
    seed=compareSeed, numCpiPd=numCpiPd, numCpiEdge=numCpiEdge);

resultFile = fullfile(resultsDir, 'exp08_compareOutputs.mat');
save(resultFile, '-struct', 'result');
save(resultFile, 'detectorNames', 'designPfa', 'factors', '-append');
fprintf('Sonuçlar kaydedildi: %s\n', resultFile);

function bases = outputThresholds(training, rank, pfa, models)
% [numCut x 5] kalibrasyonsuz eşik tabanları: CA, OS, A, B, B ilk sürüm
ordered = sort(training, 2);
bases = zeros(size(training, 1), 2 + numel(models));
bases(:, 1) = mean(training, 2);
bases(:, 2) = ordered(:, rank);
for k = 1:numel(models)
    bases(:, 2 + k) = fuzzyThresholdBase(training, rank, pfa, models{k});
end
end
