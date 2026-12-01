function pfa = caPfa(alpha, numCells)
%CAPFA CA-CFAR için eşik çarpanından yanlış alarm olasılığı.
%   pfa = caPfa(alpha, numCells)
%
%   Giriş:
%       alpha    - eşik çarpanı (eşik = alpha * eğitim ortalaması)
%       numCells - toplam eğitim hücresi sayısı N
%   Çıkış:
%       pfa - (1 + alpha/N)^(-N)
%
%   Varsayım: güçler bağımsız, aynı üstel dağılımlı (karmaşık Gauss
%   gürültü + kare-yasa dedektörü).

arguments
    alpha double {mustBeNonnegative}
    numCells (1,1) double {mustBeInteger, mustBePositive}
end

pfa = exp(-numCells * log1p(alpha / numCells));
end
