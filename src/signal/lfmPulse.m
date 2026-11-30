function [s, t] = lfmPulse(params)
%LFMPULSE Örneklenmiş temel bant LFM (chirp) darbesi üretir.
%   [s, t] = lfmPulse(params)
%
%   Giriş:
%       params - radarParams() struct'ı (B, fs, Tp kullanılır)
%   Çıkış:
%       s - [N x 1] birim genlikli karmaşık darbe, N = round(Tp*fs)
%       t - [N x 1] zaman ekseni [s]

arguments
    params (1,1) struct
end

numSamples = round(params.Tp * params.fs);
t = (0:numSamples-1).' / params.fs;
s = lfmWaveform(t, params);
end
