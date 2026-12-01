function [detections, threshold, info] = fuzzyCfar(power, pfa, model, opts)
%FUZZYCFAR Bulanık çıkarımla eşiği uyarlayan 1-D CFAR dedektörü.
%   [detections, threshold, info] = fuzzyCfar(power, pfa, model, Name=Value)
%
%   Giriş:
%       power           - [numRange x numCols] kare-yasa (güç) verisi
%       pfa             - analitik CA/OS çarpanlarında kullanılan Pfa
%       model           - fuzzyCfarModel(fis) çıktısı
%       numTrain        - her yandaki eğitim hücresi (varsayılan 16)
%       numGuard        - her yandaki koruma hücresi (varsayılan 2)
%       rankFraction    - OS sıra istatistiği oranı (varsayılan 0.75)
%       thresholdFactor - eşik tabanını çarpan kalibrasyon katsayısı
%                         (varsayılan 1: kalibrasyonsuz, Pfa garanti değil)
%   Çıkış:
%       detections - power boyutunda mantıksal matris
%       threshold  - power boyutunda eşik; test edilmeyen kenarlarda NaN
%       info       - struct: fisOutput (power boyutunda; w veya delta dB),
%                    numCells, rank
%
%   Girişlerin üyelik sınırları N = 32 (numTrain = 16) için belirlenmiştir;
%   başka pencere boyutunda yeniden ölçülmelidir.

arguments
    power (:,:) double {mustBeReal, mustBeNonnegative}
    pfa (1,1) double {mustBeGreaterThan(pfa, 0), mustBeLessThan(pfa, 1)}
    model (1,1) struct
    opts.numTrain (1,1) double {mustBeInteger, mustBePositive} = 16
    opts.numGuard (1,1) double {mustBeInteger, mustBeNonnegative} = 2
    opts.rankFraction (1,1) double {mustBePositive, ...
        mustBeLessThanOrEqual(opts.rankFraction, 1)} = 0.75
    opts.thresholdFactor (1,1) double {mustBePositive} = 1
end

[training, cutIndex] = cfarTrainingCells(power, opts.numTrain, opts.numGuard);
numCells = size(training, 2);
rank = max(1, round(opts.rankFraction * numCells));
[base, output] = fuzzyThresholdBase(training, rank, pfa, model);

threshold = nan(size(power));
threshold(cutIndex) = opts.thresholdFactor * base;
detections = power > threshold;

fisOutput = nan(size(power));
fisOutput(cutIndex) = output;
info = struct('fisOutput', fisOutput, 'numCells', numCells, 'rank', rank);
end
