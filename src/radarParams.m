function params = radarParams()
%RADARPARAMS Projenin sabit radar parametrelerini döndürür.
%   params = radarParams()
%
%   Giriş: yok.
%   Çıkış: params - aşağıdaki alanlara sahip struct
%       fc        Taşıyıcı frekans [Hz]
%       B         LFM bant genişliği [Hz]
%       fs        Örnekleme frekansı [Hz]
%       Tp        Darbe süresi [s]
%       PRF       Darbe tekrarlama frekansı [Hz]
%       numPulses CPI içindeki darbe sayısı
%       Pfa       Hedef yanlış alarm olasılığı
%       c         Işık hızı [m/s]
%       lambda    Dalga boyu [m] (türetilmiş)
%       PRI       Darbe tekrarlama aralığı [s] (türetilmiş)
%
%   Değerler referans C++ projesiyle tutarlıdır:
%   github.com/MelihAliCagman/cfar-radar-pipeline

params.fc        = 10e9;
params.B         = 10e6;
params.fs        = 20e6;
params.Tp        = 10e-6;
params.PRF       = 10e3;
params.numPulses = 64;
params.Pfa       = 1e-6;

params.c      = physconst('LightSpeed');
params.lambda = params.c / params.fc;
params.PRI    = 1 / params.PRF;
end
