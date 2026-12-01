function [factor, info] = calibrateThresholdFactor(sampleFcn, numBatches, pfa, opts)
%CALIBRATETHRESHOLDFACTOR Eşik çarpanını hedefsiz veriden ampirik ayarlar.
%   [factor, info] = calibrateThresholdFactor(sampleFcn, numBatches, pfa)
%
%   Giriş:
%       sampleFcn  - function handle; statistics = sampleFcn(m), m'inci
%                    hedefsiz veri grubu için [numCells x numDetectors]
%                    test istatistiği döndürür:
%                        istatistik = test hücresi gücü / eşik tabanı
%                    (CA/OS'de eşik tabanı gürültü kestirimidir). Dedektör
%                    kuralı "istatistik > factor" olmalıdır. Her grupta
%                    boyut aynı olmalıdır.
%       numBatches - veri grubu sayısı
%       pfa        - [1 x numPfa] hedeflenen yanlış alarm olasılıkları
%       minAlarms  - en küçük Pfa için gereken en az aşım sayısı
%                    (varsayılan 100; istatistiksel güvenilirlik sınırı)
%   Çıkış:
%       factor - [numDetectors x numPfa] eşik çarpanları
%       info   - struct: totalCells, alarmCount [1 x numPfa]
%
%   Yöntem: M hedefsiz hücrede tam round(pfa*M) istatistik çarpanı aşacak
%   şekilde, ilgili iki sıra istatistiğinin ortası alınır. Bellek için
%   yalnız en büyük değerler saklanır.

arguments
    sampleFcn (1,1) function_handle
    numBatches (1,1) double {mustBeInteger, mustBePositive}
    pfa (1,:) double {mustBeGreaterThan(pfa, 0), mustBeLessThan(pfa, 1)}
    opts.minAlarms (1,1) double {mustBeInteger, mustBePositive} = 100
end

statistics = sampleFcn(1);
[numCells, numDetectors] = size(statistics);
totalCells = numCells * numBatches;
alarmCount = round(pfa * totalCells);
if any(alarmCount < opts.minAlarms)
    error('calibrateThresholdFactor:tooFewSamples', ...
        ['Pfa = %.1e için %d hücrede yalnız %d aşım beklenir ' ...
         '(en az %d gerekli). numBatches artırılmalı.'], ...
        min(pfa), totalCells, min(alarmCount), opts.minAlarms);
end
keepCount = min(max(alarmCount) + 1, totalCells);

largest = zeros(0, numDetectors);
for m = 1:numBatches
    if m > 1
        statistics = sampleFcn(m);
        if ~isequal(size(statistics), [numCells, numDetectors])
            error('calibrateThresholdFactor:sizeChanged', ...
                'sampleFcn her grupta aynı boyutta çıktı vermeli.');
        end
    end
    largest = sort([largest; statistics], 1, 'descend');
    largest = largest(1:min(keepCount, size(largest, 1)), :);
end

factor = ((largest(alarmCount, :) + largest(alarmCount + 1, :)) / 2).';
info = struct('totalCells', totalCells, 'alarmCount', alarmCount);
end
