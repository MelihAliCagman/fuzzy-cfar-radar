function fis = buildMamdaniCfar(outputType, options)
%BUILDMAMDANICFAR Bulanık CFAR'ın Mamdani çıkarım sistemini kurar.
%   fis = buildMamdaniCfar(outputType, revision=2)
%
%   Giriş:
%       outputType - "weight"     : çıkış CA ağırlığı w, 0..1
%                                   eşik = w*T_CA + (1-w)*T_OS
%                    "correction" : çıkış OS eşiğine dB düzeltmesi
%                                   eşik = T_OS * 10^(delta/10)
%       revision   - yalnız "correction" için kural sürümü (varsayılan 2)
%                    1: homojen ortamda eşik 1.5 dB indirilir (ilk tasarım)
%                    2: homojen ortamda eşik değiştirilmez
%   Çıkış:
%       fis - mamfis nesnesi (ve: min, ima: min, birleştirme: max,
%             durulaştırma: ağırlık merkezi)
%
%   Projede ana Mamdani sistemi "correction" sürümüdür; "weight"
%   karşılaştırma için tutulur.
%
%   Girişler addCfarInputs'tan gelir. Kural tablosu iki girişin 2 x 3 = 6
%   birleşiminin tamamını kapsar:
%
%       D \ V    Dusuk            Orta             Yuksek
%   weight:
%       Kucuk    Buyuk (CA)       Orta             Kucuk (OS)
%       Buyuk    Orta             Kucuk (OS)       Kucuk (OS)
%   correction:
%       Kucuk    Ayni             Ayni             Ayni
%       Buyuk    Artir            Artir            Ayni
%
%   Gerekçe (Monte Carlo ile sınanacak tasarım varsayımları):
%     - D Kucuk, V Dusuk: homojen ortam. CA en az kayıplı kestirimdir;
%       düzeltme sürümünde OS eşiği olduğu gibi bırakılır.
%     - V Yuksek: karışan hedef belirtisi. CA eşiği şişer; OS'ye güvenilir,
%       OS eşiği ayrıca değiştirilmez.
%     - D Buyuk, V Dusuk/Orta: clutter kenarı belirtisi. Ağırlık sürümünde
%       OS'ye yaklaşılır; düzeltme sürümünde yanlış alarmı azaltmak için
%       eşik yükseltilir.
%     - D Kucuk, V Orta: belirsiz durum; ara karar.
%
%   Tasarım geçmişi (düzeltme sürümü): 1. sürümde homojen kural "Azalt"
%   (-1.5 dB) idi. Eşik çarpanı homojen gürültüde kalibre edildiği için bu
%   indirim genel çarpanın büyümesiyle geri alınıyor (+1.73 dB) ve diğer
%   ortamların eşiği göreli olarak yükseliyordu. 2. sürümde kural "Ayni"
%   yapıldı. İlk sürüm karşılaştırma için revision=1 ile kurulabilir.
%
%   Çıkış kümeleri tepe noktası etrafında simetrik üçgenlerdir ve çıkış
%   aralığı uç üçgenleri tam içerecek kadar geniştir. Böylece tek kural tam
%   ateşlendiğinde ağırlık merkezi tam üçgenin tepesine eşit olur (ör. w
%   tam 0 veya 1 olabilir).

arguments
    outputType (1,1) string {mustBeMember(outputType, ["weight","correction"])}
    options.revision (1,1) double {mustBeMember(options.revision, [1 2])} = 2
end

fis = mamfis(Name="cfar_" + outputType);
fis = addCfarInputs(fis);

switch outputType
    case "weight"
        outputName = "caWeight";
        names = ["Kucuk", "Orta", "Buyuk"];
        peaks = [0 0.5 1];
        halfWidth = 0.5;
        % Satır: D (Kucuk, Buyuk); sütun: V (Dusuk, Orta, Yuksek)
        table = ["Buyuk", "Orta",  "Kucuk"
                 "Orta",  "Kucuk", "Kucuk"];
    case "correction"
        outputName = "correctionDb";
        names = ["Azalt", "Ayni", "Artir"];
        peaks = [-1.5 0 3];     % [dB], tasarım seçimi
        halfWidth = 1.5;
        table = ["Ayni",  "Ayni",  "Ayni"
                 "Artir", "Artir", "Ayni"];
        if options.revision == 1
            table(1, 1) = "Azalt";
        else
            % "Azalt" kümesini kullanan kural kalmadı
            names = names(2:end);
            peaks = peaks(2:end);
        end
end

fis = addOutput(fis, [peaks(1)-halfWidth, peaks(end)+halfWidth], ...
    Name=outputName);
for k = 1:numel(names)
    fis = addMF(fis, outputName, "trimf", ...
        peaks(k) + [-halfWidth 0 halfWidth], Name=names(k));
end

ratioSets = ["Kucuk", "Buyuk"];
varianceSets = ["Dusuk", "Orta", "Yuksek"];
rules = strings(0, 1);
for r = 1:numel(ratioSets)
    for v = 1:numel(varianceSets)
        rules(end+1, 1) = "halfRatioDb==" + ratioSets(r) ...
            + " & normVariance==" + varianceSets(v) ...
            + " => " + outputName + "=" + table(r, v); %#ok<AGROW>
    end
end
fis = addRule(fis, rules);
end
