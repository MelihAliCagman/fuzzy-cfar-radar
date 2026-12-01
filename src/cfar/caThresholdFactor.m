function alpha = caThresholdFactor(numCells, pfa)
%CATHRESHOLDFACTOR CA-CFAR eşik çarpanını Pfa'dan analitik hesaplar.
%   alpha = caThresholdFactor(numCells, pfa)
%
%   Giriş:
%       numCells - toplam eğitim hücresi sayısı N
%       pfa      - istenen yanlış alarm olasılığı (0,1)
%   Çıkış:
%       alpha - N * (pfa^(-1/N) - 1)
%
%   Varsayım: bağımsız, aynı üstel dağılımlı güçler (bkz. caPfa).

arguments
    numCells (1,1) double {mustBeInteger, mustBePositive}
    pfa double {mustBeGreaterThan(pfa, 0), mustBeLessThan(pfa, 1)}
end

alpha = numCells * expm1(-log(pfa) / numCells);
end
