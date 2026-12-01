%EXP01_CFARPFA CA/OS-CFAR'ın homojen gürültüde gerçekleşen Pfa'sı.
%   Hedefsiz veri üzerinde Monte Carlo ile gerçekleşen Pfa ölçülür:
%     - bağımsız örnekler: analitik eşik varsayımları birebir sağlanır
%     - tam sinyal zinciri: AWGN -> darbe sıkıştırma -> Doppler FFT
%       (komşu menzil hücreleri korelasyonlu)
%   Her ikisi 1-D (menzil) ve 2-D pencereyle denenir. Sonuçlar
%   results/exp01_cfarPfa.mat dosyasına kaydedilir.
%   Figür ve tablo için: plot01_cfarPfa
%   numCpi değişkeni önceden tanımlanırsa kısa deneme yapılabilir.
%   Önce repo kökünde "startup" çalıştırılmalıdır.

if ~exist('numCpi', 'var')
    numCpi = 1000;          % her veri türü için bağımsız CPI sayısı
end
params = radarParams();
seed = 2026;
pfaDesign = [1e-3 1e-4 1e-5 1e-6];
rankFraction = 0.75;

windows = struct( ...
    'name',     {'1-D', '2-D'}, ...
    'numTrain', {16, [4 2]}, ...
    'numGuard', {2, [2 1]});
sources = ["Bağımsız örnekler", "Tam sinyal zinciri"];
detectors = ["CA", "OS"];

numFast = round(params.fs / params.PRF);
numRange = numFast - numel(lfmPulse(params)) + 1;

% Boyutlar: [kaynak, pencere, dedektör, Pfa, CPI]
falseAlarms = zeros(numel(sources), numel(windows), numel(detectors), ...
    numel(pfaDesign), numCpi);
testedCells = zeros(numel(windows), 1);

rng(seed, 'twister');
timer = tic;
for m = 1:numCpi
    maps = { ...
        abs(complexNoise(numRange, params.numPulses)).^2, ...
        abs(rangeDoppler(pulseCompress(simulateEchoes(params), params), ...
                         params)).^2};

    for s = 1:numel(sources)
        power = maps{s};
        for w = 1:numel(windows)
            windowArgs = {'numTrain', windows(w).numTrain, ...
                          'numGuard', windows(w).numGuard};
            % Gürültü kestirimi Pfa'dan bağımsızdır: bir kez hesaplanıp
            % tüm tasarım Pfa değerlerinin çarpanlarıyla karşılaştırılır.
            [~, ~, caInfo] = caCfar(power, pfaDesign(1), windowArgs{:});
            [~, ~, osInfo] = osCfar(power, pfaDesign(1), windowArgs{:}, ...
                rankFraction=rankFraction);
            alphas = { ...
                caThresholdFactor(caInfo.numCells, pfaDesign), ...
                osThresholdFactor(osInfo.numCells, osInfo.rank, pfaDesign)};
            estimates = {caInfo.noiseEstimate, osInfo.noiseEstimate};

            tested = ~isnan(estimates{1});
            testedCells(w) = nnz(tested);
            for d = 1:numel(detectors)
                ratio = power(tested) ./ estimates{d}(tested);
                falseAlarms(s, w, d, :, m) = sum(ratio > alphas{d}, 1);
            end
            windows(w).numCells = caInfo.numCells;
        end
    end

    if mod(m, 100) == 0
        fprintf('CPI %d/%d (%.0f s)\n', m, numCpi, toc(timer));
    end
end

totalCells = testedCells * numCpi;          % [pencere x 1]
cellsPerWindow = reshape(totalCells, 1, []);
pfaMeasured = sum(falseAlarms, 5) ./ cellsPerWindow;
% Standart hata CPI'lar arası dağılımdan: aynı haritadaki yanlış alarmlar
% korelasyonlu olabildiği için binom varsayımı kullanılmaz.
pfaStdError = std(falseAlarms, 0, 5) * sqrt(numCpi) ./ cellsPerWindow;
alarmCount = sum(falseAlarms, 5);

resultsDir = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'results');
if ~isfolder(resultsDir)
    mkdir(resultsDir);
end
resultFile = fullfile(resultsDir, 'exp01_cfarPfa.mat');
save(resultFile, 'params', 'seed', 'numCpi', 'pfaDesign', 'rankFraction', ...
    'windows', 'sources', 'detectors', 'totalCells', 'alarmCount', ...
    'pfaMeasured', 'pfaStdError');
fprintf('Sonuçlar kaydedildi: %s\n', resultFile);
