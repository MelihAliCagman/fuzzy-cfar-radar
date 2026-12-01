%EXP02_CFARDEMO Klasik CFAR'ların sinyal zinciri örnek sahnesine uygulanması.
%   exp00_signalChain sonucundaki range-Doppler haritasına 1-D ve 2-D
%   CA/OS-CFAR uygular ve results/exp02_cfarDemo.mat dosyasına kaydeder.
%   Bu tek bir gerçeklemedir; başarım karşılaştırması DEĞİLDİR (Pd ve
%   clutter kenarı istatistikleri Monte Carlo deneylerinde ölçülecek).
%   Figürler için: plot02_cfarDemo

resultsDir = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'results');
inputFile = fullfile(resultsDir, 'exp00_signalChain.mat');
if ~isfile(inputFile)
    error('exp02_cfarDemo:missingInput', 'Önce exp00_signalChain çalıştırın.');
end
scene = load(inputFile);

pfa = scene.params.Pfa;
power = abs(scene.rdMap).^2;

% Tespiti hedefe sayma toleransı (hedef ana lobunun çevresi)
rangeTolerance = 30;        % [m]
velocityTolerance = 2.5;    % [m/s], yaklaşık bir Doppler hücresi
[velocityGrid, rangeGrid] = meshgrid(scene.velocityAxis, scene.rangeAxis);
targetMask = false([size(power), numel(scene.targets)]);
for k = 1:numel(scene.targets)
    targetMask(:,:,k) = ...
        abs(rangeGrid - scene.targets(k).range) <= rangeTolerance & ...
        abs(velocityGrid - scene.targets(k).velocity) <= velocityTolerance;
end
inClutterRange = rangeGrid >= scene.clutter.rangeInterval(1) & ...
    rangeGrid <= scene.clutter.rangeInterval(2);

configs = struct( ...
    'name',     {'CA 1-D', 'OS 1-D', 'CA 2-D', 'OS 2-D'}, ...
    'detector', {@caCfar, @osCfar, @caCfar, @osCfar}, ...
    'numTrain', {16, 16, [4 2], [4 2]}, ...
    'numGuard', {2, 2, [2 1], [2 1]});

fprintf('\n%-8s %4s %4s %4s | hedef dışı tespit: %10s %12s\n', ...
    'Dedektör', 'H1', 'H2', 'H3', 'clutter içi', 'clutter dışı');
for c = 1:numel(configs)
    [detections, threshold] = configs(c).detector(power, pfa, ...
        numTrain=configs(c).numTrain, numGuard=configs(c).numGuard);
    hit = squeeze(any(detections & targetMask, [1 2])).';
    other = detections & ~any(targetMask, 3);
    configs(c).detections = detections;
    configs(c).threshold = threshold;
    configs(c).targetHit = hit;
    configs(c).otherInClutter = nnz(other & inClutterRange);
    configs(c).otherOutside = nnz(other & ~inClutterRange);
    answers = repmat("yok", size(hit));
    answers(hit) = "var";
    fprintf('%-8s %4s %4s %4s | %29d %12d\n', configs(c).name, answers, ...
        configs(c).otherInClutter, configs(c).otherOutside);
end

resultFile = fullfile(resultsDir, 'exp02_cfarDemo.mat');
save(resultFile, 'pfa', 'configs', 'rangeTolerance', 'velocityTolerance');
fprintf('Sonuçlar kaydedildi: %s\n', resultFile);
