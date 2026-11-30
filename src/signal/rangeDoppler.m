function [rdMap, velocityAxis, dopplerAxis] = rangeDoppler(y, params, opts)
%RANGEDOPPLER Yavaş zaman FFT'si ile range-Doppler haritası üretir.
%   [rdMap, velocityAxis, dopplerAxis] = rangeDoppler(y, params, Name=Value)
%
%   Giriş:
%       y      - [numRange x numPulses] darbe sıkıştırılmış sinyal
%       params - radarParams() struct'ı
%       window - Doppler penceresi: "none" (varsayılan; gürültü Doppler
%                hücreleri arasında bağımsız kalır), "hann" veya "hamming"
%   Çıkış:
%       rdMap        - [numRange x numPulses] karmaşık harita; sıfır Doppler
%                      ortadadır (fftshift). FFT pencere normuna bölünür,
%                      beyaz gürültünün gücü değişmez.
%       velocityAxis - [1 x numPulses] radyal hız [m/s], + yaklaşan
%       dopplerAxis  - [1 x numPulses] Doppler frekansı [Hz]

arguments
    y (:,:) double
    params (1,1) struct
    opts.window (1,1) string ...
        {mustBeMember(opts.window, ["none","hann","hamming"])} = "none"
end

numPulses = size(y, 2);
switch opts.window
    case "none"
        taper = ones(1, numPulses);
    case "hann"
        taper = hann(numPulses).';
    case "hamming"
        taper = hamming(numPulses).';
end

rdMap = fftshift(fft(y .* taper, [], 2), 2) / norm(taper);

dopplerAxis = (-floor(numPulses/2) : ceil(numPulses/2)-1) * params.PRF / numPulses;
velocityAxis = dopplerAxis * params.lambda / 2;
end
