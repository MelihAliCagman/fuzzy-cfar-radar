function fis = buildSugenoCfar(outputType)
%BUILDSUGENOCFAR Mamdani kural tabanının sıfırıncı derece Sugeno sürümü.
%   fis = buildSugenoCfar(outputType)
%
%   Giriş:
%       outputType - "weight" veya "correction" (bkz. buildMamdaniCfar)
%   Çıkış:
%       fis - sugfis nesnesi (ve: min, durulaştırma: ağırlıklı ortalama)
%
%   Girişler, üyelik fonksiyonları ve kurallar Mamdani sistemiyle aynıdır;
%   kurallar doğrudan buildMamdaniCfar çıktısından kopyalanır. Her Mamdani
%   çıkış üçgeni, tepe noktasına eşit bir sabitle değiştirilir.
%
%   "ve" işlemi bilerek Mamdani'deki gibi min seçilmiştir (sugfis
%   varsayılanı prod'dur). Böylece iki sistem arasındaki fark yalnız çıkış
%   biçiminden ve birleştirme/durulaştırmadan gelir.
%
%   Tek bir çıkış kümesi etkin olduğunda iki sistem aynı sonucu verir
%   (simetrik üçgenin ağırlık merkezi tepesidir); farklar yalnız geçiş
%   bölgelerinde oluşur.

arguments
    outputType (1,1) string {mustBeMember(outputType, ["weight","correction"])}
end

mamdani = buildMamdaniCfar(outputType);
output = mamdani.Outputs(1);

fis = sugfis(Name="cfar_" + outputType + "_sugeno", AndMethod="min");
fis = addCfarInputs(fis);
fis = addOutput(fis, output.Range, Name=output.Name);
for k = 1:numel(output.MembershipFunctions)
    triangle = output.MembershipFunctions(k);
    fis = addMF(fis, output.Name, "constant", triangle.Parameters(2), ...
        Name=triangle.Name);
end
% Kural satırı: [girişler çıkış ağırlık bağlaç]
rules = [vertcat(mamdani.Rules.Antecedent), ...
    vertcat(mamdani.Rules.Consequent), vertcat(mamdani.Rules.Weight), ...
    vertcat(mamdani.Rules.Connection)];
fis = addRule(fis, rules);
end
