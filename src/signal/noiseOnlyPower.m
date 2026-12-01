function power = noiseOnlyPower(params)
%NOISEONLYPOWER Hedefsiz AWGN'in tam sinyal zincirindeki güç haritası.
%   power = noiseOnlyPower(params)
%
%   Giriş:
%       params - radarParams() struct'ı
%   Çıkış:
%       power - [numRange x numPulses] kare-yasa range-Doppler haritası
%               (AWGN -> darbe sıkıştırma -> Doppler FFT, pencereler
%               varsayılan); ortalama güç 1

arguments
    params (1,1) struct
end

power = abs(rangeDoppler(pulseCompress(simulateEchoes(params), params), ...
    params)).^2;
end
