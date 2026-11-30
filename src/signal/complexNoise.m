function n = complexNoise(numRows, numCols)
%COMPLEXNOISE Birim güçlü, dairesel simetrik karmaşık Gauss gürültüsü.
%   n = complexNoise(numRows, numCols)
%
%   Giriş:
%       numRows, numCols - çıkış boyutu
%   Çıkış:
%       n - [numRows x numCols] karmaşık matris, E|n|^2 = 1

arguments
    numRows (1,1) double {mustBeInteger, mustBeNonnegative}
    numCols (1,1) double {mustBeInteger, mustBeNonnegative}
end

n = (randn(numRows, numCols) + 1j*randn(numRows, numCols)) / sqrt(2);
end
