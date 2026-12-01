function model = fuzzyCfarModel(fis, opts)
%FUZZYCFARMODEL FIS'i hızlı değerlendirme tablosuna dönüştürür.
%   model = fuzzyCfarModel(fis, Name=Value)
%
%   Giriş:
%       fis      - addCfarInputs girişli mamfis veya sugfis; tek çıkışı
%                  "caWeight" ya da "correctionDb"
%       gridStep - tablo adımı, iki girişte de (varsayılan 0.025)
%   Çıkış:
%       model - struct:
%           outputType  "weight" veya "correction"
%           lookup      griddedInterpolant; lookup(D, V) FIS çıkışını
%                       doğrusal aradeğerlemeyle verir
%           upperLimit  [1 x 2] girişlerin doyduğu değerler; D ve V
%                       değerlendirmeden önce [0, upperLimit] aralığına
%                       kırpılmalıdır
%
%   evalfis yüz milyonlarca hücre için çok yavaş olduğundan FIS bir kez
%   ızgara üzerinde değerlendirilir. Her girişte en sağdaki yamuğun tam
%   üyeliğe ulaştığı noktadan sonra tüm üyelikler sabittir; bu yüzden
%   kırpma sonucu değiştirmez.

arguments
    fis (1,1)
    opts.gridStep (1,1) double {mustBePositive} = 0.025
end

switch fis.Outputs(1).Name
    case "caWeight"
        outputType = "weight";
    case "correctionDb"
        outputType = "correction";
    otherwise
        error('fuzzyCfarModel:unknownOutput', ...
            'Çıkış adı caWeight veya correctionDb olmalı.');
end

upperLimit = zeros(1, 2);
axisValues = cell(1, 2);
for k = 1:2
    lastSet = fis.Inputs(k).MembershipFunctions(end);
    upperLimit(k) = lastSet.Parameters(2);   % tam üyeliğin başladığı nokta
    upperLimit(k) = ceil(upperLimit(k)/opts.gridStep) * opts.gridStep;
    axisValues{k} = (0:opts.gridStep:upperLimit(k) + opts.gridStep/2).';
    upperLimit(k) = axisValues{k}(end);
end

[ratio, variance] = ndgrid(axisValues{1}, axisValues{2});
values = evalfis(fis, [ratio(:), variance(:)]);
lookup = griddedInterpolant(ratio, variance, ...
    reshape(values, size(ratio)), 'linear', 'nearest');

model = struct('outputType', outputType, 'lookup', lookup, ...
    'upperLimit', upperLimit);
end
