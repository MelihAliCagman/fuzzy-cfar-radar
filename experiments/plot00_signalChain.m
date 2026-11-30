%PLOT00_SIGNALCHAIN exp00_signalChain sonuçlarının figürlerini üretir.
%   results/exp00_signalChain.mat dosyasını okur; LFM darbesi, sıkıştırılmış
%   darbe ve range-Doppler haritası figürlerini results/figures/ altına
%   300 dpi PNG olarak kaydeder.

projectRoot = fileparts(fileparts(mfilename('fullpath')));
data = load(fullfile(projectRoot, 'results', 'exp00_signalChain.mat'));
figureDir = fullfile(projectRoot, 'results', 'figures');
if ~isfolder(figureDir)
    mkdir(figureDir);
end

% --- 1) LFM darbesi ---
fig = figure('Color', 'w', 'Position', [100 100 900 600], 'Theme', 'light');
layout = tiledlayout(fig, 2, 1);
ax = nexttile(layout);
plot(ax, data.pulseTime*1e6, real(data.pulse), ...
     data.pulseTime*1e6, imag(data.pulse));
xlabel(ax, 'Zaman (\mus)'); ylabel(ax, 'Genlik');
legend(ax, 'Gerçel (I)', 'Sanal (Q)'); grid(ax, 'on');
title(ax, 'Temel bant LFM darbesi');
ax = nexttile(layout);
instFreq = diff(unwrap(angle(data.pulse))) * data.params.fs / (2*pi);
plot(ax, data.pulseTime(1:end-1)*1e6, instFreq/1e6);
xlabel(ax, 'Zaman (\mus)'); ylabel(ax, 'Frekans (MHz)'); grid(ax, 'on');
title(ax, 'Anlık frekans');
exportgraphics(fig, fullfile(figureDir, 'signal_lfmPulse.png'), 'Resolution', 300);

% --- 2) Darbe sıkıştırma ---
fig = figure('Color', 'w', 'Position', [100 100 900 700], 'Theme', 'light');
layout = tiledlayout(fig, 2, 1);
ax = nexttile(layout);
% Yalnız gösterim için bant sınırlı aradeğerleme (örnek aralığı ~7.5 m)
upFactor = 16;
numFine = upFactor * numel(data.rangeAxis);
fineRange = (0:numFine-1).' * (data.rangeAxis(2) / upFactor);
fineMf = interpft(data.cleanMf(:,1), numFine);
fineTaylor = interpft(data.cleanTaylor(:,1), numFine);
peak = max(abs(fineMf));
plot(ax, fineRange, powerDb(fineMf/peak), ...
     fineRange, powerDb(fineTaylor/peak));
xlim(ax, data.targets(1).range + [-200 200]); ylim(ax, [-60 3]);
xlabel(ax, 'Menzil (m)'); ylabel(ax, 'Normalize güç (dB)'); grid(ax, 'on');
legend(ax, 'Matched filter', 'Taylor pencereli');
title(ax, 'Sıkıştırılmış darbe (tek hedef, gürültüsüz)');
ax = nexttile(layout);
plot(ax, data.rangeAxis/1e3, powerDb(data.compressed(:,1)));
ylim(ax, [-20 45]); xlim(ax, [0 data.rangeAxis(end)/1e3]);
xlabel(ax, 'Menzil (km)'); ylabel(ax, 'Güç (dB, gürültü = 0 dB)'); grid(ax, 'on');
title(ax, 'Tek darbe: 3 hedef (H1-H3), AWGN ve 8-11 km Weibull clutter');
for k = 1:numel(data.targets)
    xline(ax, data.targets(k).range/1e3, 'r:', sprintf('H%d', k));
end
exportgraphics(fig, fullfile(figureDir, 'signal_pulseCompression.png'), 'Resolution', 300);

% --- 3) Range-Doppler haritası ---
fig = figure('Color', 'w', 'Position', [100 100 900 650], 'Theme', 'light');
ax = axes(fig);
plotRangeDoppler(ax, data.rdMap, data.rangeAxis, data.velocityAxis);
hold(ax, 'on');
plot(ax, [data.targets.velocity], [data.targets.range]/1e3, ...
    'wo', 'MarkerSize', 14, 'LineWidth', 1.2);
title(ax, 'Range-Doppler haritası (daireler: gerçek hedef konumları)');
exportgraphics(fig, fullfile(figureDir, 'signal_rangeDoppler.png'), 'Resolution', 300);

fprintf('Figürler kaydedildi: %s\n', figureDir);
