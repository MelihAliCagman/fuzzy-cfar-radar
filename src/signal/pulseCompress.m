function [y, rangeAxis] = pulseCompress(rx, params, opts)
%PULSECOMPRESS Matched filter ile darbe sıkıştırma.
%   [y, rangeAxis] = pulseCompress(rx, params, Name=Value)
%
%   Giriş:
%       rx     - [numFast x numPulses] alıcı sinyali (hızlı zaman sütunda)
%       params - radarParams() struct'ı
%       window - filtre penceresi: "none" (varsayılan, tam matched filter),
%                "hamming" veya "taylor" (yan lob bastırır; ana lob
%                genişler ve SNR bir miktar düşer)
%   Çıkış:
%       y         - [numRange x numPulses] sıkıştırılmış sinyal. Yalnız
%                   darbenin tamamının alındığı hücreler döndürülür
%                   (numRange = numFast - N + 1), böylece gürültü seviyesi
%                   tüm menzilde aynıdır.
%       rangeAxis - [numRange x 1] menzil ekseni [m]
%
%   Filtre birim normludur: beyaz gürültünün gücü değişmez, N örneklik
%   darbenin tepe SNR'ı (pencere yokken) N kat artar.

arguments
    rx (:,:) double
    params (1,1) struct
    opts.window (1,1) string ...
        {mustBeMember(opts.window, ["none","hamming","taylor"])} = "none"
end

pulse = lfmPulse(params);
numSamples = numel(pulse);
numFast = size(rx, 1);
if numFast < numSamples
    error('pulseCompress:shortInput', ...
        'Sinyal darbeden kısa olamaz (%d < %d).', numFast, numSamples);
end

switch opts.window
    case "none"
        taper = ones(numSamples, 1);
    case "hamming"
        taper = hamming(numSamples);
    case "taylor"
        taper = taylorwin(numSamples, 5, -35);
end
reference = pulse .* taper;
reference = reference / norm(reference);

% FFT ile çapraz korelasyon
nfft = 2^nextpow2(numFast + numSamples - 1);
y = ifft(fft(rx, nfft, 1) .* conj(fft(reference, nfft)), [], 1);
y = y(1:numFast - numSamples + 1, :);

rangeAxis = (0:size(y,1)-1).' * params.c / (2*params.fs);
end
