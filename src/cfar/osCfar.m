function [detections, threshold, info] = osCfar(power, pfa, opts)
%OSCFAR Sıra istatistikli (OS) CFAR dedektörü, 1-D veya 2-D.
%   [detections, threshold, info] = osCfar(power, pfa, Name=Value)
%
%   Giriş:
%       power        - [numRange x numCols] kare-yasa (güç) verisi
%       pfa          - istenen yanlış alarm olasılığı
%       numTrain     - her yandaki eğitim hücresi; skaler: 1-D (menzil
%                      boyunca, varsayılan 16), [Tr Td]: 2-D
%       numGuard     - her yandaki koruma hücresi; numTrain ile aynı
%                      uzunlukta (varsayılan 2)
%       rankFraction - sıra istatistiği oranı; k = round(rankFraction*N)
%                      (varsayılan 0.75)
%       thresholdFactor - verilirse analitik çarpan yerine kullanılır
%                      (ör. kalibre edilmiş çarpan); bu durumda pfa
%                      eşiği etkilemez
%   Çıkış:
%       detections - power boyutunda mantıksal matris
%       threshold  - power boyutunda eşik; test edilmeyen kenarlarda NaN
%       info       - struct: noiseEstimate (power boyutunda), alpha,
%                    numCells, rank
%
%   Karar: power > alpha * (küçükten büyüğe sıralı k'inci eğitim değeri).

arguments
    power (:,:) double {mustBeReal, mustBeNonnegative}
    pfa (1,1) double {mustBeGreaterThan(pfa, 0), mustBeLessThan(pfa, 1)}
    opts.numTrain (1,:) double = 16
    opts.numGuard (1,:) double = 2
    opts.thresholdFactor double {mustBeScalarOrEmpty, mustBePositive} = []
    opts.rankFraction (1,1) double {mustBePositive, ...
        mustBeLessThanOrEqual(opts.rankFraction, 1)} = 0.75
end

[training, cutIndex] = cfarTrainingCells(power, opts.numTrain, opts.numGuard);
numCells = size(training, 2);
rank = max(1, round(opts.rankFraction * numCells));
if isempty(opts.thresholdFactor)
    alpha = osThresholdFactor(numCells, rank, pfa);
else
    alpha = opts.thresholdFactor;
end

ordered = sort(training, 2);
noiseEstimate = nan(size(power));
noiseEstimate(cutIndex) = ordered(:, rank);
threshold = alpha * noiseEstimate;
detections = power > threshold;

info = struct('noiseEstimate', noiseEstimate, 'alpha', alpha, ...
    'numCells', numCells, 'rank', rank);
end
