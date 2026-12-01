function [systems, names] = cfarVariants()
%CFARVARIANTS Karşılaştırılan çıkarım/durulaştırma sürümlerini döndürür.
%   [systems, names] = cfarVariants()
%
%   Çıkış:
%       systems - hücre dizisi: seçilen "correction" tasarımının beş
%                 Mamdani durulaştırma sürümü ve Sugeno sürümü
%       names   - sürüm adları
%
%   Not: MATLAB'da "som" ve "lom", en büyük üyelikli noktalar arasından
%   MUTLAK DEĞERCE en küçük / en büyük olanı seçer. Çıkış ekseni negatif
%   değerleri de içerdiğinden bu, "en soldaki / en sağdaki nokta" ile aynı
%   değildir.

methods = ["centroid", "bisector", "mom", "lom", "som"];
names = ["Mamdani " + ["centroid", "bisector", "MOM", "LOM", "SOM"], ...
    "Sugeno"];
systems = cell(1, numel(names));
for k = 1:numel(methods)
    fis = buildMamdaniCfar("correction");
    fis.DefuzzificationMethod = methods(k);
    systems{k} = fis;
end
systems{end} = buildSugenoCfar("correction");
end
