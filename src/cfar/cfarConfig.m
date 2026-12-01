function config = cfarConfig()
%CFARCONFIG Deneylerde kullanılan ortak CFAR pencere ayarları.
%   config = cfarConfig()
%
%   Giriş: yok.
%   Çıkış: config - struct
%       rankFraction  OS sıra istatistiği oranı (k = round(rankFraction*N))
%       windows       [1 x 2] struct: name, numTrain, numGuard (her yandaki
%                     hücre sayıları; 1-D skaler, 2-D [menzil Doppler])
%
%   Kalibre edilen eşik çarpanları bu ayarlara bağlıdır: ayar değişirse
%   exp03_calibrateCfar yeniden çalıştırılmalıdır.

config.rankFraction = 0.75;
config.windows = struct( ...
    'name',     {'1-D', '2-D'}, ...
    'numTrain', {16, [4 2]}, ...
    'numGuard', {2, [2 1]});
end
