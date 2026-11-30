function rx = simulateEchoes(params, opts)
%SIMULATEECHOES Bir CPI boyunca temel bant alıcı sinyalini üretir.
%   rx = simulateEchoes(params, Name=Value)
%
%   Giriş:
%       params     - radarParams() struct'ı
%       targets    - struct dizisi (boş olabilir), alanları:
%                      range    menzil [m]
%                      velocity radyal hız [m/s], + yaklaşan
%                      snrDb    darbe sıkıştırma ÖNCESİ, örnek başına SNR [dB]
%       clutter    - [] (yok) veya struct, alanları:
%                      rangeInterval [başlangıç bitiş] [m] (bitiş Inf olabilir)
%                      cnrDb         darbe sıkıştırma SONRASI, darbe başına
%                                    clutter/gürültü oranı [dB]
%                      distribution, shape, velocityStd, meanVelocity
%                                    (isteğe bağlı, bkz. generateClutter)
%       noisePower - karmaşık AWGN gücü (varsayılan 1, 0 = gürültüsüz).
%                    SNR ve CNR birim gürültü gücüne göre tanımlıdır.
%   Çıkış:
%       rx - [numFast x numPulses] matris, numFast = round(fs/PRF)
%
%   Basitleştirmeler: CPI içinde menzil kayması (range migration) ve
%   gönderim sırasındaki alıcı körlüğü (eclipsing) modellenmez. Her hedef
%   yankısı bir PRI içine tam sığmalıdır.

arguments
    params (1,1) struct
    opts.targets struct = struct('range', {}, 'velocity', {}, 'snrDb', {})
    opts.clutter = []
    opts.noisePower (1,1) double {mustBeNonnegative, mustBeFinite} = 1
end

numFast = round(params.fs / params.PRF);
numPulses = params.numPulses;
fastTime = (0:numFast-1).' / params.fs;
slowTime = (0:numPulses-1) * params.PRI;

rx = sqrt(opts.noisePower) * complexNoise(numFast, numPulses);

for k = 1:numel(opts.targets)
    target = opts.targets(k);
    delay = 2*target.range / params.c;
    if delay < 0 || delay + params.Tp > params.PRI
        error('simulateEchoes:targetRange', ...
            'Hedef menzili [0, %.0f] m aralığında olmalı.', ...
            params.c*(params.PRI - params.Tp)/2);
    end
    doppler = 2*target.velocity / params.lambda;
    amplitude = 10^(target.snrDb/20);
    carrierPhase = exp(-4j*pi*target.range / params.lambda);

    envelope = lfmWaveform(fastTime - delay, params) ...
        .* exp(2j*pi*doppler*fastTime);
    rx = rx + (amplitude * carrierPhase * envelope) ...
        .* exp(2j*pi*doppler*slowTime);
end

if ~isempty(opts.clutter)
    rx = rx + clutterEcho(params, opts.clutter, numFast);
end
end

function echo = clutterEcho(params, cfg, numFast)
% Menzil hücresi yansıtıcılığını gönderilen darbeyle konvolüsyona sokar.
rangeStep = params.c / (2*params.fs);
cellRange = (0:numFast-1).' * rangeStep;
inRegion = cellRange >= cfg.rangeInterval(1) & cellRange <= cfg.rangeInterval(2);

modelArgs = namedargs2cell(rmfield(cfg, {'rangeInterval', 'cnrDb'}));
reflectivity = zeros(numFast, params.numPulses);
reflectivity(inRegion, :) = generateClutter(nnz(inRegion), params, modelArgs{:});

% Hücre gücünü, sıkıştırma sonrası clutter/gürültü oranı cnrDb olacak
% şekilde ölçekle (komşu hücreler ana lob ve yan loblar üzerinden eklenir).
pulse = lfmPulse(params);
autoCorr = conv(pulse, conj(flipud(pulse)));
cellPower = 10^(cfg.cnrDb/10) * numel(pulse) / sum(abs(autoCorr).^2);

echo = sqrt(cellPower) * filter(pulse, 1, reflectivity);
end
