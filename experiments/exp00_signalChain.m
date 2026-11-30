%EXP00_SIGNALCHAIN Sinyal zinciri örnek senaryosu.
%   Üç hedef ve bir Weibull clutter bölgesi içeren bir CPI üretir, darbe
%   sıkıştırma ve range-Doppler işlemlerini uygular, sonuçları
%   results/exp00_signalChain.mat dosyasına kaydeder.
%   Figürler için: plot00_signalChain
%   Önce repo kökünde "startup" çalıştırılmalıdır.

params = radarParams();
seed = 42;
rng(seed, 'twister');

% snrDb: darbe sıkıştırma öncesi, örnek başına SNR
targets = struct( ...
    'range',    {3000, 6000, 9000}, ...
    'velocity', {  30,  -45,   20}, ...
    'snrDb',    { -10,  -15,  -10});

clutter = struct( ...
    'rangeInterval', [8000, 11000], ...
    'cnrDb', 20, ...
    'distribution', "weibull", ...
    'shape', 1.5, ...
    'velocityStd', 1, ...
    'meanVelocity', 0);

% Tam senaryo
rx = simulateEchoes(params, targets=targets, clutter=clutter);
[compressed, rangeAxis] = pulseCompress(rx, params);
[rdMap, velocityAxis] = rangeDoppler(compressed, params);

% İlk hedefin gürültüsüz yankısı (darbe sıkıştırma davranışını göstermek için)
cleanRx = simulateEchoes(params, targets=targets(1), noisePower=0);
cleanMf = pulseCompress(cleanRx, params);
cleanTaylor = pulseCompress(cleanRx, params, window="taylor");

[pulse, pulseTime] = lfmPulse(params);

resultsDir = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'results');
if ~isfolder(resultsDir)
    mkdir(resultsDir);
end
resultFile = fullfile(resultsDir, 'exp00_signalChain.mat');
save(resultFile, 'params', 'seed', 'targets', 'clutter', 'pulse', ...
    'pulseTime', 'compressed', 'rangeAxis', 'rdMap', 'velocityAxis', ...
    'cleanMf', 'cleanTaylor');
fprintf('Sonuçlar kaydedildi: %s\n', resultFile);
