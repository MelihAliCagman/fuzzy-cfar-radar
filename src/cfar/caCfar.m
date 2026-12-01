function [detections, threshold, info] = caCfar(power, pfa, opts)
%CACFAR Hücre ortalamalı (CA) CFAR dedektörü, 1-D veya 2-D.
%   [detections, threshold, info] = caCfar(power, pfa, Name=Value)
%
%   Giriş:
%       power    - [numRange x numCols] kare-yasa (güç) verisi, ör.
%                  abs(rdMap).^2
%       pfa      - istenen yanlış alarm olasılığı
%       numTrain - her yandaki eğitim hücresi; skaler: 1-D (menzil boyunca,
%                  varsayılan 16), [Tr Td]: 2-D
%       numGuard - her yandaki koruma hücresi; numTrain ile aynı uzunlukta
%                  (varsayılan 2; matched filter ana lobunu kapsar)
%       thresholdFactor - verilirse analitik çarpan yerine kullanılır
%                  (ör. kalibre edilmiş çarpan); bu durumda pfa eşiği
%                  etkilemez
%   Çıkış:
%       detections - power boyutunda mantıksal matris
%       threshold  - power boyutunda eşik; test edilmeyen kenarlarda NaN
%       info       - struct: noiseEstimate (power boyutunda), alpha,
%                    numCells
%
%   Karar: power > alpha * (eğitim hücrelerinin ortalaması).

arguments
    power (:,:) double {mustBeReal, mustBeNonnegative}
    pfa (1,1) double {mustBeGreaterThan(pfa, 0), mustBeLessThan(pfa, 1)}
    opts.numTrain (1,:) double = 16
    opts.numGuard (1,:) double = 2
    opts.thresholdFactor double {mustBeScalarOrEmpty, mustBePositive} = []
end

[training, cutIndex] = cfarTrainingCells(power, opts.numTrain, opts.numGuard);
numCells = size(training, 2);
if isempty(opts.thresholdFactor)
    alpha = caThresholdFactor(numCells, pfa);
else
    alpha = opts.thresholdFactor;
end

noiseEstimate = nan(size(power));
noiseEstimate(cutIndex) = mean(training, 2);
threshold = alpha * noiseEstimate;
detections = power > threshold;   % NaN ile karşılaştırma false verir

info = struct('noiseEstimate', noiseEstimate, 'alpha', alpha, ...
    'numCells', numCells);
end
