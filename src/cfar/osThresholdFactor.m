function alpha = osThresholdFactor(numCells, rank, pfa)
%OSTHRESHOLDFACTOR OS-CFAR eşik çarpanını Pfa'dan hesaplar.
%   alpha = osThresholdFactor(numCells, rank, pfa)
%
%   Giriş:
%       numCells - toplam eğitim hücresi sayısı N
%       rank     - sıra istatistiği k
%       pfa      - istenen yanlış alarm olasılığı (0,1)
%   Çıkış:
%       alpha - osPfa(alpha, N, k) = pfa denkleminin çözümü
%
%   Denklemin kapalı çözümü yoktur; analitik Pfa ifadesi log ölçeğinde
%   fzero ile sayısal olarak çözülür.

arguments
    numCells (1,1) double {mustBeInteger, mustBePositive}
    rank (1,1) double {mustBeInteger, mustBePositive, ...
        mustBeLessThanOrEqual(rank, numCells)}
    pfa double {mustBeGreaterThan(pfa, 0), mustBeLessThan(pfa, 1)}
end

alpha = zeros(size(pfa));
for k = 1:numel(pfa)
    target = log(pfa(k));
    residual = @(a) log(osPfa(a, numCells, rank)) - target;
    % Pfa alpha ile monoton azalır: kökü içeren aralığı genişlet.
    upper = 1;
    while residual(upper) > 0
        upper = 2*upper;
    end
    alpha(k) = fzero(residual, [0 upper]);
end
end
