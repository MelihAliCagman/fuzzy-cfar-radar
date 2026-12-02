function scene = demoScene(opts)
%DEMOSCENE Canlı demo için tek CPI'lık senaryo üretir.
%   scene = demoScene(Name=Value)
%
%   Giriş:
%       snrDb       - ana hedefin range-Doppler hücresindeki SNR'ı [dB]
%                     (grafiklerdeki SNR ile aynı; darbe sıkıştırma ve
%                     Doppler kazancı içeride çıkarılır)
%       cnrDb       - clutter/gürültü oranı [dB]; -Inf: clutter yok
%       edgeRange   - clutter kenarının menzili [m]; clutter kenardan
%                     sonuna kadar uzanır
%       numTargets  - 0..4. Diğer hedefler ana hedefle aynı hız
%                     sütununda, yakın menzilde ve +10 dB daha güçlüdür
%       nearEdge    - true: ana hedef kenarın gürültü tarafında, 6 hücre
%                     yanında
%       seed        - rastgele sayı tohumu (aynı tohum aynı gürültü)
%   Çıkış:
%       scene - struct: power [menzil x hız], rangeAxis [m], velocityAxis
%               [m/s], targets (range, velocity, snrDb, row, col),
%               edgeRow (clutter yoksa NaN)
%
%   Clutter, grafiklerdeki clutter kenarı deneyinde olduğu gibi bütün hız
%   sütunlarına yayılır (velocityStd = Inf).

arguments
    opts.snrDb (1,1) double = 20
    opts.cnrDb (1,1) double = -Inf
    opts.edgeRange (1,1) double = 7500
    opts.numTargets (1,1) double {mustBeInteger, mustBeNonnegative, ...
        mustBeLessThanOrEqual(opts.numTargets, 4)} = 1
    opts.nearEdge (1,1) logical = false
    opts.seed (1,1) double = 1
end

params = radarParams();
rangeStep = params.c / (2*params.fs);
numSamples = numel(lfmPulse(params));
gainDb = 10*log10(numSamples * params.numPulses);   % sıkıştırma + Doppler FFT
velocityStep = params.lambda / (2 * params.PRI * params.numPulses);

edgeCell = round(opts.edgeRange / rangeStep);
if opts.nearEdge
    mainCell = edgeCell - 6;
    offsets = [0 -5 -9 -13];
else
    mainCell = 400;
    offsets = [0 6 -9 13];
end
velocity = 13 * velocityStep;                        % hücre merkezinde

targets = struct('range', {}, 'velocity', {}, 'snrDb', {});
for j = 1:opts.numTargets
    rdSnr = opts.snrDb + 10*(j > 1);
    targets(j) = struct('range', (mainCell + offsets(j)) * rangeStep, ...
        'velocity', velocity, 'snrDb', rdSnr - gainDb);
end

clutter = [];
if isfinite(opts.cnrDb)
    clutter = struct('rangeInterval', [edgeCell*rangeStep, Inf], ...
        'cnrDb', opts.cnrDb, 'velocityStd', Inf);
end

rng(opts.seed, 'twister');
rx = simulateEchoes(params, targets=targets, clutter=clutter);
[compressed, rangeAxis] = pulseCompress(rx, params);
[rdMap, velocityAxis] = rangeDoppler(compressed, params);

rows = zeros(1, numel(targets));
cols = zeros(1, numel(targets));
for j = 1:numel(targets)
    [~, rows(j)] = min(abs(rangeAxis - targets(j).range));
    [~, cols(j)] = min(abs(velocityAxis - targets(j).velocity));
end
% Raporlanan SNR range-Doppler hücresindekidir
for j = 1:numel(targets)
    targets(j).snrDb = targets(j).snrDb + gainDb;
end
edgeRow = NaN;
if ~isempty(clutter)
    [~, edgeRow] = min(abs(rangeAxis - edgeCell*rangeStep));
end

scene = struct('power', abs(rdMap).^2, 'rangeAxis', rangeAxis(:), ...
    'velocityAxis', velocityAxis(:), 'targets', targets, ...
    'rows', rows, 'cols', cols, 'edgeRow', edgeRow);
end
