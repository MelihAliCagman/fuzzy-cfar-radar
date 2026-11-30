function s = lfmWaveform(t, params)
%LFMWAVEFORM LFM darbesini verilen anlarda hesaplar (kesirli gecikme için).
%   s = lfmWaveform(t, params)
%
%   Giriş:
%       t      - zaman anları [s], darbe başlangıcına göre (herhangi boyut)
%       params - radarParams() struct'ı (B, fs, Tp kullanılır)
%   Çıkış:
%       s - t ile aynı boyutta karmaşık zarf; 0 <= t < Tp dışında sıfır.
%           Anlık frekans -B/2'den +B/2'ye doğrusal artar.

arguments
    t double {mustBeReal}
    params (1,1) struct
end

chirpRate = params.B / params.Tp;
% Yuvarlama hataları darbe sınırındaki örneği kaydırmasın.
tol = 1e-6 / params.fs;
inPulse = t >= -tol & t < params.Tp - tol;
s = inPulse .* exp(1j*pi*chirpRate*(t - params.Tp/2).^2);
end
