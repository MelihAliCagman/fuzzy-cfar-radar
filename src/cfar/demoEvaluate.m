function result = demoEvaluate(scene, detectors)
%DEMOEVALUATE Beş dedektörü senaryoda çalıştırır ve ölçütleri hesaplar.
%   result = demoEvaluate(scene, detectors)
%
%   Giriş:
%       scene     - demoScene çıktısı
%       detectors - demoDetectors çıktısı
%   Çıkış:
%       result - struct:
%           detections  [menzil x hız x 5] mantıksal tespit haritaları
%           found       [hedef x 5] hedef çevresinde (±2 menzil, ±1 hız
%                       hücresi) tespit var mı
%           falseAlarms [1 x 5] hedef çevresi (±3 menzil, ±1 hız) dışındaki
%                       tespit hücreleri
%           edgeAlarms  [1 x 5] bunların clutter tarafındakileri
%
%   Tek bir senaryodur (tek deneme): sonuçlar rastgeledir ve Monte Carlo
%   sonuçlarının yerine geçmez.

arguments
    scene (1,1) struct
    detectors (1,1) struct
end

power = scene.power;
[numRange, numCols] = size(power);
window = detectors.window;
[training, cutIndex] = cfarTrainingCells(power, window.numTrain, window.numGuard);
threshold = detectors.thresholds(training);
cut = power(cutIndex);
numDetectors = size(threshold, 2);

detections = false(numRange, numCols, numDetectors);
for d = 1:numDetectors
    map = false(numRange, numCols);
    map(cutIndex) = cut > threshold(:, d);
    detections(:, :, d) = map;
end

numTargets = numel(scene.rows);
found = false(numTargets, numDetectors);
nearAny = false(numRange, numCols);
for j = 1:numTargets
    rowRange = max(1, scene.rows(j)-3) : min(numRange, scene.rows(j)+3);
    colRange = mod(scene.cols(j) + (-1:1) - 1, numCols) + 1;
    nearAny(rowRange, colRange) = true;
    hitRows = max(1, scene.rows(j)-2) : min(numRange, scene.rows(j)+2);
    for d = 1:numDetectors
        found(j, d) = any(detections(hitRows, colRange, d), 'all');
    end
end

falseAlarms = zeros(1, numDetectors);
edgeAlarms = zeros(1, numDetectors);
clutterSide = false(numRange, numCols);
if ~isnan(scene.edgeRow)
    clutterSide(scene.edgeRow:end, :) = true;
end
for d = 1:numDetectors
    outside = detections(:, :, d) & ~nearAny;
    falseAlarms(d) = nnz(outside);
    edgeAlarms(d) = nnz(outside & clutterSide);
end

result = struct('detections', detections, 'found', found, ...
    'falseAlarms', falseAlarms, 'edgeAlarms', edgeAlarms);
end
