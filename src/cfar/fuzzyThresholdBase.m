function [base, fisOutput] = fuzzyThresholdBase(training, rank, pfa, model)
%FUZZYTHRESHOLDBASE Eğitim hücrelerinden bulanık eşik tabanını hesaplar.
%   [base, fisOutput] = fuzzyThresholdBase(training, rank, pfa, model)
%
%   Giriş:
%       training - [numCut x N] 1-D eğitim hücreleri (cfarTrainingCells)
%       rank     - OS sıra istatistiği k
%       pfa      - analitik CA ve OS çarpanlarının hesaplandığı Pfa;
%                  vektör verilirse her değer için bir taban sütunu
%       model    - fuzzyCfarModel çıktısı
%   Çıkış:
%       base      - [numCut x numel(pfa)] eşik tabanı:
%                     weight:     w*T_CA + (1-w)*T_OS
%                     correction: T_OS * 10^(delta/10)
%                   T_CA = alpha_CA*ortalama, T_OS = alpha_OS*x(k);
%                   alpha değerleri analitiktir.
%       fisOutput - [numCut x 1] bulanık çıkış (w veya delta [dB])
%
%   Eşik = çarpan * base. Çarpan 1 iken Pfa GARANTİ DEĞİLDİR; çarpan
%   hedefsiz veride kalibre edilmelidir (calibrateThresholdFactor).

arguments
    training (:,:) double
    rank (1,1) double {mustBeInteger, mustBePositive}
    pfa (1,:) double {mustBeGreaterThan(pfa, 0), mustBeLessThan(pfa, 1)}
    model (1,1) struct
end

numCells = size(training, 2);
features = cfarFeatures(training, rank);
ratio = min(features.halfRatioDb, model.upperLimit(1));
variance = min(features.normVariance, model.upperLimit(2));
% Eğitim hücrelerinin tümü sıfırsa oranlar tanımsız olur: homojen say.
ratio(isnan(ratio)) = 0;
variance(isnan(variance)) = 0;
fisOutput = model.lookup(ratio, variance);

ordered = sort(training, 2);
thresholdOs = ordered(:, rank) * osThresholdFactor(numCells, rank, pfa);

switch model.outputType
    case "weight"
        thresholdCa = mean(training, 2) * caThresholdFactor(numCells, pfa);
        weight = min(max(fisOutput, 0), 1);
        base = weight .* thresholdCa + (1 - weight) .* thresholdOs;
    case "correction"
        base = thresholdOs .* 10.^(fisOutput/10);
end
end
