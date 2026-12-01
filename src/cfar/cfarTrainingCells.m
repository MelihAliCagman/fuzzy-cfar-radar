function [training, cutIndex] = cfarTrainingCells(power, numTrain, numGuard)
%CFARTRAININGCELLS Her test hücresinin eğitim hücrelerini toplar (1-D/2-D).
%   [training, cutIndex] = cfarTrainingCells(power, numTrain, numGuard)
%
%   Giriş:
%       power    - [numRange x numCols] kare-yasa (güç) verisi
%       numTrain - her YANDAKİ eğitim hücresi sayısı:
%                    skaler    -> 1-D CFAR, menzil (satır) boyunca, her
%                                 sütun bağımsız işlenir
%                    [Tr Td]   -> 2-D CFAR, [menzil Doppler] bant genişliği
%       numGuard - her yandaki koruma hücresi sayısı; numTrain ile aynı
%                  uzunlukta ([Gr] veya [Gr Gd])
%   Çıkış:
%       training - [numCut x N] eğitim hücresi güçleri. 1-D'de ilk N/2 sütun
%                  ön (daha yakın menzil), son N/2 sütun arka (daha uzak
%                  menzil) penceredir.
%       cutIndex - [numCut x 1] satırlara karşılık gelen test hücrelerinin
%                  power içindeki doğrusal indisleri
%
%   Menzilde pencerenin tam sığmadığı kenar hücreleri test edilmez.
%   2-D'de Doppler ekseni dairesel sarılır (FFT hız ekseni periyodiktir).

arguments
    power (:,:) double {mustBeReal, mustBeNonnegative}
    numTrain (1,:) double {mustBeInteger, mustBeNonnegative}
    numGuard (1,:) double {mustBeInteger, mustBeNonnegative}
end

if ~any(numel(numTrain) == [1 2]) || numel(numGuard) ~= numel(numTrain)
    error('cfarTrainingCells:windowSize', ...
        'numTrain ve numGuard 1 veya 2 elemanlı ve aynı uzunlukta olmalı.');
end

[numRange, numCols] = size(power);
halfRange = numTrain(1) + numGuard(1);

% Pencere içindeki eğitim hücrelerinin test hücresine göre konumları
if isscalar(numTrain)
    rangeOffset = [-halfRange:-numGuard(1)-1, numGuard(1)+1:halfRange].';
    colOffset = zeros(size(rangeOffset));
    halfCols = 0;
else
    halfCols = numTrain(2) + numGuard(2);
    [dc, dr] = meshgrid(-halfCols:halfCols, -halfRange:halfRange);
    isTraining = abs(dr) > numGuard(1) | abs(dc) > numGuard(2);
    rangeOffset = dr(isTraining);
    colOffset = dc(isTraining);
end

if isempty(rangeOffset)
    error('cfarTrainingCells:noTraining', 'En az bir eğitim hücresi olmalı.');
end
if 2*halfRange + 1 > numRange || 2*halfCols + 1 > numCols
    error('cfarTrainingCells:windowTooLarge', ...
        'CFAR penceresi veriden büyük olamaz.');
end

cutRows = (halfRange+1 : numRange-halfRange).';
[rowGrid, colGrid] = ndgrid(cutRows, 1:numCols);
cutIndex = sub2ind([numRange numCols], rowGrid(:), colGrid(:));

trainRows = rowGrid(:) + rangeOffset.';
trainCols = mod(colGrid(:) + colOffset.' - 1, numCols) + 1;
training = power(trainRows + (trainCols - 1)*numRange);
% Tek test hücresinde indeksleme biçimi bozulmasın.
training = reshape(training, numel(cutIndex), numel(rangeOffset));
end
