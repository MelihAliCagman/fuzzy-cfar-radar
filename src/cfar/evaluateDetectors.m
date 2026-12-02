function result = evaluateDetectors(thresholdFcn, numDetectors, opts)
%EVALUATEDETECTORS 1-D CFAR dedektörlerini ortak senaryolarda dener.
%   result = evaluateDetectors(thresholdFcn, numDetectors, Name=Value)
%
%   Giriş:
%       thresholdFcn - @(training) -> [numCut x numDetectors] eşik
%                      (kalibrasyon çarpanları dahil)
%       numDetectors - dedektör sayısı
%       seed         - rastgele sayı tohumu (zorunlu)
%       numCpiPd     - Pd deneyindeki CPI sayısı (varsayılan 150)
%       numCpiEdge   - clutter kenarı deneyindeki CPI sayısı (1500)
%       snrDb        - hedef SNR değerleri, dB (varsayılan 5:2.5:35)
%   Çıkış:
%       result - struct:
%           pd            [senaryo x dedektör x SNR] homojen, 1 ve 2
%                         karışan hedef
%           edgePfa       [konum x dedektör x CNR] hedefsiz yanlış alarm
%           edgePd        [dedektör x SNR x CNR] kenarın gürültü tarafında,
%                         kenar yakınında Pd
%           offsets       kenara göre konum (<= 0 gürültü, > 0 clutter)
%           pdCpi         [CPI x senaryo x dedektör x SNR] CPI başına tespit
%                         sayısı (güven aralığı için; deneme sayısı
%                         trialsPerCpi)
%           edgeAlarmCpi  [CPI x dedektör x 2] CPI başına hedefsiz alarm
%                         sayısı; 3. boyut: 1 clutter tarafı, 2 gürültü
%                         tarafı. edgeCnrIndex: CPI'nın CNR indisi
%           edgeHitCpi    [CPI x dedektör x SNR] kenar yakını tespit sayısı
%                         (hedef denenmeyen CPI'larda sıfır; edgeHitMask)
%           ve deney ayarları
%
%   SNR, range-Doppler hücresindeki ortalama hedef gücünün gürültü gücüne
%   oranıdır; hedef genliği Swerling 1 (Rayleigh) dalgalanır. Hedefler tam
%   menzil örneğine yerleştirilir ve sıkıştırma yan loblarını içerir.
%   Bütün dedektörler aynı veriyle denenir; dedektör sayısı rastgele sayı
%   akışını değiştirmez.

arguments
    thresholdFcn (1,1) function_handle
    numDetectors (1,1) double {mustBeInteger, mustBePositive}
    opts.seed (1,1) double
    opts.numCpiPd (1,1) double {mustBeInteger, mustBePositive} = 150
    opts.numCpiEdge (1,1) double {mustBeInteger, mustBePositive} = 1500
    opts.snrDb (1,:) double = 5:2.5:35
end

params = radarParams();
config = cfarConfig();
window = config.windows(1);
halfSpan = window.numTrain + window.numGuard;
snrDb = opts.snrDb;
interfererInrDb = [15 30];
clutterCnrDb = [10 20];
edgeRow = 900;

pulse = lfmPulse(params);
response = conv(pulse, conj(flipud(pulse))) / numel(pulse);
responseLag = (-(numel(pulse)-1) : numel(pulse)-1).';
numCols = params.numPulses;
rangeStep = params.c / (2*params.fs);
detect = @(map) detectAll(abs(map).^2, window, thresholdFcn);

pdNames = ["Homojen", "1 karışan hedef", "2 karışan hedef"];
cutRows = [250 700 1150 1600];
hits = zeros(numel(pdNames), numDetectors, numel(snrDb));
trials = zeros(numel(pdNames), 1);
pdCpi = zeros(opts.numCpiPd, numel(pdNames), numDetectors, numel(snrDb));

rng(opts.seed, 'twister');
fprintf('Pd deneyi: %d CPI\n', opts.numCpiPd);
for m = 1:opts.numCpiPd
    noiseMap = rangeDoppler(pulseCompress(simulateEchoes(params), params), params);
    for s = 1:numel(pdNames)
        numInterferers = s - 1;
        for row0 = cutRows
            rows = (row0-halfSpan : row0+halfSpan).';
            patch = noiseMap(rows, :);
            % Karışan hedefler (sütun başına rastgele konum, genlik, faz)
            for col = 1:numCols
                offsets = randomOffsets(numInterferers, window.numGuard, halfSpan);
                for q = 1:numInterferers
                    inr = 10^((interfererInrDb(1) + diff(interfererInrDb)*rand)/10);
                    patch(:, col) = addTarget(patch(:, col), halfSpan+1+offsets(q), ...
                        sqrt(inr)*complexNoise(1,1), response, responseLag);
                end
            end
            % Aynı rastgele sayılar bütün SNR'larda: eğriler pürüzsüzleşir
            swerling = complexNoise(1, numCols);
            for i = 1:numel(snrDb)
                map = patch;
                for col = 1:numCols
                    map(:, col) = addTarget(map(:, col), halfSpan+1, ...
                        10^(snrDb(i)/20)*swerling(col), response, responseLag);
                end
                detected = detect(map);
                counts = reshape(sum(detected, 1), 1, []);
                hits(s, :, i) = hits(s, :, i) + counts;
                pdCpi(m, s, :, i) = squeeze(pdCpi(m, s, :, i)).' + counts;
            end
            trials(s) = trials(s) + numCols;
        end
    end
    if mod(m, 25) == 0
        fprintf('  %d/%d\n', m, opts.numCpiPd);
    end
end

fprintf('Clutter kenarı deneyi: %d CPI\n', opts.numCpiEdge);
edgeRows = (edgeRow-2*halfSpan+1 : edgeRow+2*halfSpan).';
% test edilen satırlar: kenarın her iki yanında halfSpan hücre
edgeOffsets = (-halfSpan+1 : halfSpan).';   % <= 0 gürültü, > 0 clutter
edgeAlarms = zeros(numel(edgeOffsets), numDetectors, numel(clutterCnrDb));
edgeTrials = zeros(numel(clutterCnrDb), 1);
nearOffsets = [-12 -7 -3];                  % gürültü tarafında hedef konumları
edgeHits = zeros(numDetectors, numel(snrDb), numel(clutterCnrDb));
edgeHitTrials = zeros(numel(clutterCnrDb), 1);
edgeAlarmCpi = zeros(opts.numCpiEdge, numDetectors, 2);
edgeCnrIndex = zeros(opts.numCpiEdge, 1);
edgeHitCpi = zeros(opts.numCpiEdge, numDetectors, numel(snrDb));
edgeHitMask = false(opts.numCpiEdge, 1);
for m = 1:opts.numCpiEdge
    c = mod(m, numel(clutterCnrDb)) + 1;
    clutter = struct('rangeInterval', [edgeRow*rangeStep, Inf], ...
        'cnrDb', clutterCnrDb(c), 'velocityStd', Inf);
    rx = simulateEchoes(params, clutter=clutter);
    map = rangeDoppler(pulseCompress(rx, params), params);
    detected = detect(map(edgeRows, :));
    % satırlar: edgeRows(halfSpan+1 : end-halfSpan)
    detected = reshape(detected, numel(edgeOffsets), numCols, numDetectors);
    edgeAlarms(:, :, c) = edgeAlarms(:, :, c) + reshape(sum(detected, 2), [], numDetectors);
    edgeTrials(c) = edgeTrials(c) + numCols;
    edgeCnrIndex(m) = c;
    edgeAlarmCpi(m, :, 1) = reshape(sum(detected(edgeOffsets > 0, :, :), [1 2]), 1, []);
    edgeAlarmCpi(m, :, 2) = reshape(sum(detected(edgeOffsets <= 0, :, :), [1 2]), 1, []);

    if m <= 10*opts.numCpiPd
        offset = nearOffsets(mod(m, numel(nearOffsets)) + 1);
        row0 = edgeRow + offset;
        patch = map(row0-halfSpan : row0+halfSpan, :);
        swerling = complexNoise(1, numCols);
        for i = 1:numel(snrDb)
            withTarget = patch;
            for col = 1:numCols
                withTarget(:, col) = addTarget(withTarget(:, col), halfSpan+1, ...
                    10^(snrDb(i)/20)*swerling(col), response, responseLag);
            end
            found = detect(withTarget);
            edgeHits(:, i, c) = edgeHits(:, i, c) + sum(found, 1).';
            edgeHitCpi(m, :, i) = sum(found, 1);
        end
        edgeHitTrials(c) = edgeHitTrials(c) + numCols;
        edgeHitMask(m) = true;
    end
    if mod(m, 250) == 0
        fprintf('  %d/%d\n', m, opts.numCpiEdge);
    end
end

result = struct('seed', opts.seed, 'snrDb', snrDb, 'pdNames', pdNames, ...
    'pd', hits ./ trials, 'trials', trials, ...
    'interfererInrDb', interfererInrDb, 'clutterCnrDb', clutterCnrDb, ...
    'offsets', edgeOffsets, ...
    'edgePfa', edgeAlarms ./ reshape(edgeTrials, 1, 1, []), ...
    'edgeTrials', edgeTrials, ...
    'edgePd', edgeHits ./ reshape(edgeHitTrials, 1, 1, []), ...
    'edgeHitTrials', edgeHitTrials, 'nearOffsets', nearOffsets, ...
    'numCpiPd', opts.numCpiPd, 'numCpiEdge', opts.numCpiEdge, ...
    'pdCpi', pdCpi, 'trialsPerCpi', numCols*numel(cutRows), ...
    'edgeAlarmCpi', edgeAlarmCpi, 'edgeCnrIndex', edgeCnrIndex, ...
    'edgeHitCpi', edgeHitCpi, 'edgeHitMask', edgeHitMask);
end

function detected = detectAll(power, window, thresholdFcn)
% [numCut x numDetectors] mantıksal tespit
[training, cutIndex] = cfarTrainingCells(power, window.numTrain, window.numGuard);
detected = power(cutIndex) > thresholdFcn(training);
end

function column = addTarget(column, row, amplitude, response, lag)
% Sıkıştırılmış hedef yanıtını (yan loblarıyla) sütuna ekler.
rows = row + lag;
valid = rows >= 1 & rows <= numel(column);
column(rows(valid)) = column(rows(valid)) + amplitude * response(valid);
end

function offsets = randomOffsets(count, numGuard, halfSpan)
% Eğitim hücrelerinde birbirinden farklı rastgele konumlar
offsets = zeros(1, count);
while count > 0 && (numel(unique(offsets)) < count || any(offsets == 0))
    offsets = randi([numGuard+2, halfSpan], 1, count) ...
        .* (2*randi([0 1], 1, count) - 1);
end
end
