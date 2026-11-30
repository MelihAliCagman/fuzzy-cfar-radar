function clutter = generateClutter(numRange, params, opts)
%GENERATECLUTTER Birim ortalama güçlü clutter yansıtıcılığı üretir.
%   clutter = generateClutter(numRange, params, Name=Value)
%
%   Giriş:
%       numRange     - menzil hücresi sayısı
%       params       - radarParams() struct'ı
%       distribution - "rayleigh" (varsayılan), "weibull" veya "k"
%       shape        - Weibull şekil parametresi (2 = Rayleigh; küçüldükçe
%                      kuyruk ağırlaşır) veya K dağılımı şekil parametresi
%                      nu (büyüdükçe Rayleigh'e yaklaşır). Rayleigh'de
%                      kullanılmaz.
%       velocityStd  - Gauss Doppler spektrumunun hız standart sapması [m/s].
%                      0: darbeler arası tam korelasyonlu,
%                      Inf: darbeler arası bağımsız
%       meanVelocity - ortalama clutter hızı [m/s], + yaklaşan
%   Çıkış:
%       clutter - [numRange x params.numPulses] karmaşık matris, E|c|^2 = 1
%
%   Model: Rayleigh benek (speckle) yavaş zamanda Gauss spektrumuyla
%   renklendirilir. K dağılımı bileşik Gauss modelidir: her menzil
%   hücresindeki benek, CPI boyunca sabit gamma dağılımlı bir doku
%   (texture) ile çarpılır. Weibull, beneğin genliğine belleksiz doğrusal
%   olmayan dönüşüm uygulanarak elde edilir (faz korunur); bu dönüşüm yavaş
%   zaman korelasyonunu bir miktar değiştirir.

arguments
    numRange (1,1) double {mustBeInteger, mustBeNonnegative}
    params (1,1) struct
    opts.distribution (1,1) string ...
        {mustBeMember(opts.distribution, ["rayleigh","weibull","k"])} = "rayleigh"
    opts.shape (1,1) double {mustBePositive} = 2
    opts.velocityStd (1,1) double {mustBeNonnegative} = 1
    opts.meanVelocity (1,1) double {mustBeReal, mustBeFinite} = 0
end

numPulses = params.numPulses;
meanDoppler = 2*opts.meanVelocity / params.lambda;
stdDoppler = 2*opts.velocityStd / params.lambda;

if isinf(stdDoppler)
    speckle = complexNoise(numRange, numPulses);
elseif stdDoppler == 0
    slowTime = (0:numPulses-1) * params.PRI;
    speckle = complexNoise(numRange, 1) .* exp(2j*pi*meanDoppler*slowTime);
else
    % Dairesel korelasyonun etkisini azaltmak için uzun blok üretip kırp.
    blockLength = 8*numPulses;
    freq = (0:blockLength-1) * params.PRF / blockLength;
    % PRF'e sarılmış frekans farkı, [-PRF/2, PRF/2)
    delta = mod(freq - meanDoppler + params.PRF/2, params.PRF) - params.PRF/2;
    spectrum = exp(-delta.^2 / (2*stdDoppler^2));
    if sum(spectrum) == 0   % spektrum frekans ızgarasından dar
        [~, nearest] = min(abs(delta));
        spectrum(nearest) = 1;
    end
    gain = sqrt(spectrum / mean(spectrum));
    speckle = ifft(fft(complexNoise(numRange, blockLength), [], 2) .* gain, [], 2);
    speckle = speckle(:, 1:numPulses);
end

switch opts.distribution
    case "rayleigh"
        clutter = speckle;
    case "weibull"
        % |g|^2 ~ Exp(1) olduğundan |g|^(2/k) ~ Weibull(1, k).
        k = opts.shape;
        amplitude = abs(speckle).^(2/k) / sqrt(gamma(1 + 2/k));
        clutter = amplitude .* exp(1j*angle(speckle));
    case "k"
        nu = opts.shape;
        texture = gamrnd(nu, 1/nu, numRange, 1);
        clutter = sqrt(texture) .* speckle;
end
end
