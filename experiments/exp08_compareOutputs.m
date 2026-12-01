%EXP08_COMPAREOUTPUTS İki bulanık çıkış seçeneğini CA ve OS ile karşılaştırır.
%   Dört dedektör, kalibre eşiklerle (tasarım Pfa = 1e-6) 1-D pencerede
%   denenir. Ölçütler sonuçlar görülmeden belirlenmiştir:
%     1) Homojen gürültüde Pd-SNR
%     2) Eğitim penceresinde 1 ve 2 karışan hedef varken Pd-SNR
%     3) Clutter kenarında hedefsiz yanlış alarm oranı (konuma göre)
%     4) Kenarın gürültü tarafında, kenar yakınında Pd-SNR
%   SNR, range-Doppler hücresindeki ortalama hedef gücünün gürültü gücüne
%   oranıdır; hedef genliği Swerling 1 (Rayleigh) dalgalanır. Hedefler tam
%   menzil örneğine yerleştirilir ve sıkıştırma yan loblarını içerir.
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

params = radarParams();
config = cfarConfig();
window = config.windows(1);
rank = round(config.rankFraction * 2 * window.numTrain);
halfSpan = window.numTrain + window.numGuard;
if ~exist('designPfa', 'var')
    designPfa = 1e-6;
end
if ~exist('compareSeed', 'var')
    compareSeed = 9001;
end
seed = compareSeed;
snrDb = 5:2.5:35;
interfererInrDb = [15 30];
clutterCnrDb = [10 20];
edgeRow = 900;

detectorNames = ["CA", "OS", "Bulanık A (ağırlık)", ...
    "Bulanık B (düzeltme)", "B ilk sürüm"];
setup.rank = rank;
setup.pfa = designPfa;
setup.models = {fuzzyCfarModel(buildMamdaniCfar("weight")), ...
                fuzzyCfarModel(buildMamdaniCfar("correction")), ...
                fuzzyCfarModel(buildMamdaniCfar("correction", revision=1))};
pickClassic = classic.pfaTarget == designPfa;
pickFuzzy = fuzzy.pfaTarget == designPfa;
[~, fuzzyRow] = ismember(["weight", "correction", "correctionV1"], ...
    fuzzy.outputTypes);
setup.factor = [classic.calibratedFactor(1, 1, pickClassic), ...
                classic.calibratedFactor(1, 2, pickClassic), ...
                fuzzy.fuzzyFactor(fuzzyRow, pickFuzzy).'];
numDetectors = numel(detectorNames);

pulse = lfmPulse(params);
response = conv(pulse, conj(flipud(pulse))) / numel(pulse);
responseLag = (-(numel(pulse)-1) : numel(pulse)-1).';
numCols = params.numPulses;
rangeStep = params.c / (2*params.fs);

pdNames = ["Homojen", "1 karışan hedef", "2 karışan hedef"];
cutRows = [250 700 1150 1600];
hits = zeros(numel(pdNames), numDetectors, numel(snrDb));
trials = zeros(numel(pdNames), 1);

rng(seed, 'twister');
fprintf('Pd deneyi: %d CPI\n', numCpiPd);
for m = 1:numCpiPd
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
                detected = detectAll(abs(map).^2, window, setup);
                hits(s, :, i) = hits(s, :, i) + reshape(sum(detected, 1), 1, []);
            end
            trials(s) = trials(s) + numCols;
        end
    end
    if mod(m, 25) == 0
        fprintf('  %d/%d\n', m, numCpiPd);
    end
end
pd = hits ./ trials;

fprintf('Clutter kenarı deneyi: %d CPI\n', numCpiEdge);
edgeRows = (edgeRow-2*halfSpan+1 : edgeRow+2*halfSpan).';
% test edilen satırlar: kenarın her iki yanında halfSpan hücre
offsets = (-halfSpan+1 : halfSpan).';      % <= 0 gürültü, > 0 clutter
edgeAlarms = zeros(numel(offsets), numDetectors, numel(clutterCnrDb));
edgeTrials = zeros(numel(clutterCnrDb), 1);
nearOffsets = [-12 -7 -3];                 % gürültü tarafında hedef konumları
edgeHits = zeros(numDetectors, numel(snrDb), numel(clutterCnrDb));
edgeHitTrials = zeros(numel(clutterCnrDb), 1);
for m = 1:numCpiEdge
    c = mod(m, numel(clutterCnrDb)) + 1;
    clutter = struct('rangeInterval', [edgeRow*rangeStep, Inf], ...
        'cnrDb', clutterCnrDb(c), 'velocityStd', Inf);
    rx = simulateEchoes(params, clutter=clutter);
    map = rangeDoppler(pulseCompress(rx, params), params);
    subMap = map(edgeRows, :);
    detected = detectAll(abs(subMap).^2, window, setup);
    % detectAll satırları: edgeRows(halfSpan+1 : end-halfSpan)
    detected = reshape(detected, numel(offsets), numCols, numDetectors);
    edgeAlarms(:, :, c) = edgeAlarms(:, :, c) + reshape(sum(detected, 2), [], numDetectors);
    edgeTrials(c) = edgeTrials(c) + numCols;

    if m <= 10*numCpiPd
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
            found = detectAll(abs(withTarget).^2, window, setup);
            edgeHits(:, i, c) = edgeHits(:, i, c) + sum(found, 1).';
        end
        edgeHitTrials(c) = edgeHitTrials(c) + numCols;
    end
    if mod(m, 250) == 0
        fprintf('  %d/%d\n', m, numCpiEdge);
    end
end
edgePfa = edgeAlarms ./ reshape(edgeTrials, 1, 1, []);
edgePd = edgeHits ./ reshape(edgeHitTrials, 1, 1, []);

resultFile = fullfile(resultsDir, 'exp08_compareOutputs.mat');
factors = setup.factor;
save(resultFile, 'seed', 'designPfa', 'snrDb', 'detectorNames', 'pdNames', ...
    'pd', 'trials', 'interfererInrDb', 'clutterCnrDb', 'offsets', ...
    'edgePfa', 'edgeTrials', 'edgePd', 'edgeHitTrials', 'nearOffsets', ...
    'factors', 'numCpiPd', 'numCpiEdge');
fprintf('Sonuçlar kaydedildi: %s\n', resultFile);

function detected = detectAll(power, window, setup)
% [numCut x 5] mantıksal: CA, OS, Bulanık A, Bulanık B, B ilk sürüm
[training, cutIndex] = cfarTrainingCells(power, window.numTrain, window.numGuard);
ordered = sort(training, 2);
cut = power(cutIndex);
bases = [mean(training, 2), ordered(:, setup.rank), ...
    fuzzyThresholdBase(training, setup.rank, setup.pfa, setup.models{1}), ...
    fuzzyThresholdBase(training, setup.rank, setup.pfa, setup.models{2}), ...
    fuzzyThresholdBase(training, setup.rank, setup.pfa, setup.models{3})];
detected = cut > bases .* setup.factor;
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
