function features = cfarFeatures(training, rank)
%CFARFEATURES Eğitim hücrelerinden ortam göstergeleri (aday bulanık girişler).
%   features = cfarFeatures(training, rank)
%
%   Giriş:
%       training - [numCut x N] eğitim hücresi güçleri (1-D pencere; ilk N/2
%                  sütun ön, son N/2 sütun arka pencere; bkz.
%                  cfarTrainingCells)
%       rank     - sıra istatistiği k (OS-CFAR'daki ile aynı)
%   Çıkış:
%       features - struct, her alan [numCut x 1]:
%           halfRatioDb  |10*log10(ön ortalama / arka ortalama)| [dB]
%           normVariance tüm penceredeki varyans / ortalama^2 (yansız
%                        olmayan, N'ye bölünen varyans)
%           meanToOsDb   10*log10(ortalama / sıralı k'inci değer) [dB]
%           maxHalfVar   iki yarım pencerenin normalize varyanslarının
%                        büyüğü
%
%   Tüm ölçüler arka planın mutlak seviyesinden bağımsızdır (güçler aynı
%   katsayıyla ölçeklenince değişmez).

arguments
    training (:,:) double {mustBeReal, mustBeNonnegative}
    rank (1,1) double {mustBeInteger, mustBePositive}
end

numCells = size(training, 2);
if mod(numCells, 2) ~= 0 || rank > numCells
    error('cfarFeatures:windowSize', ...
        'Eğitim hücresi sayısı çift ve rank <= N olmalı.');
end

leading = training(:, 1:numCells/2);
trailing = training(:, numCells/2+1:end);
ordered = sort(training, 2);
overallMean = mean(training, 2);

features.halfRatioDb = abs(10*log10(mean(leading, 2) ./ mean(trailing, 2)));
features.normVariance = normalizedVariance(training);
features.meanToOsDb = 10*log10(overallMean ./ ordered(:, rank));
features.maxHalfVar = max(normalizedVariance(leading), ...
                          normalizedVariance(trailing));
end

function v = normalizedVariance(x)
v = var(x, 1, 2) ./ mean(x, 2).^2;
end
