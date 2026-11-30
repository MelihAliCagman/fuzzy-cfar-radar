function pDb = powerDb(x)
%POWERDB Karmaşık genliğin gücünü dB olarak döndürür.
%   pDb = powerDb(x)
%
%   Giriş:
%       x - gerçel veya karmaşık genlik dizisi
%   Çıkış:
%       pDb - 10*log10(|x|^2); log10(0) oluşmaması için alt sınır realmin

arguments
    x double
end

pDb = 10*log10(max(abs(x).^2, realmin));
end
