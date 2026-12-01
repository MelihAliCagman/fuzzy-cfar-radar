function pfa = osPfa(alpha, numCells, rank)
%OSPFA OS-CFAR için eşik çarpanından yanlış alarm olasılığı.
%   pfa = osPfa(alpha, numCells, rank)
%
%   Giriş:
%       alpha    - eşik çarpanı (eşik = alpha * sıralı k'inci değer)
%       numCells - toplam eğitim hücresi sayısı N
%       rank     - sıra istatistiği k (1 = en küçük, N = en büyük)
%   Çıkış:
%       pfa - prod_{i=0}^{k-1} (N-i) / (N-i+alpha)
%
%   Varsayım: bağımsız, aynı üstel dağılımlı güçler.

arguments
    alpha double {mustBeNonnegative}
    numCells (1,1) double {mustBeInteger, mustBePositive}
    rank (1,1) double {mustBeInteger, mustBePositive, ...
        mustBeLessThanOrEqual(rank, numCells)}
end

remaining = numCells - (0:rank-1);
pfa = reshape(exp(-sum(log1p(alpha(:) ./ remaining), 2)), size(alpha));
end
