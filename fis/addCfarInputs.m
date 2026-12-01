function fis = addCfarInputs(fis)
%ADDCFARINPUTS Bulanık CFAR'ın girişlerini ve üyelik fonksiyonlarını ekler.
%   fis = addCfarInputs(fis)
%
%   Giriş:
%       fis - girişsiz mamfis veya sugfis nesnesi
%   Çıkış:
%       fis - iki girişi tanımlanmış nesne. Mamdani ve Sugeno sürümleri aynı
%             girişleri bu fonksiyondan alır.
%
%   Girişler (bkz. cfarFeatures, 1-D pencere, N = 32):
%     halfRatioDb  - ön/arka eğitim penceresi ortalama farkı [dB]
%                    kümeler: Kucuk, Buyuk
%     normVariance - eğitim hücrelerinin normalize varyansı
%                    kümeler: Dusuk, Orta, Yuksek
%
%   Sınırlar exp04_fuzzyInputs ölçümlerinin yüzdeliklerine dayanır
%   (yuvarlanmış):
%       2.5 / 5.5 dB : homojen ortamda halfRatioDb %75 / %99
%       1.0 / 1.9    : homojen ortamda normVariance %75 / %99
%       4.0          : kenar (test hücresi gürültü tarafında) %75
%       5.9          : 2 karışan hedef, medyan
%   Yamuk fonksiyonlar kullanılır ve her girişte üyeliklerin toplamı her
%   noktada 1'dir (komşu kümeler doğrusal olarak birbirine devreder).
%
%   Aralık dışı değerler değerlendirmeden önce aralığa kırpılmalıdır.
%   normVariance'ın N = 32 için kuramsal üst sınırı N - 1 = 31'dir.

arguments
    fis (1,1)
end

ratioLimit = 40;      % [dB]; ölçülen en büyük değerlerin üzerinde
varianceLimit = 31;   % N - 1

ratioBreak = [2.5 5.5];
lowBreak = [1.0 1.9];
highBreak = [4.0 5.9];

fis = addInput(fis, [0 ratioLimit], Name="halfRatioDb");
fis = addMF(fis, "halfRatioDb", "trapmf", [0 0 ratioBreak], Name="Kucuk");
fis = addMF(fis, "halfRatioDb", "trapmf", ...
    [ratioBreak ratioLimit ratioLimit], Name="Buyuk");

fis = addInput(fis, [0 varianceLimit], Name="normVariance");
fis = addMF(fis, "normVariance", "trapmf", [0 0 lowBreak], Name="Dusuk");
fis = addMF(fis, "normVariance", "trapmf", [lowBreak highBreak], Name="Orta");
fis = addMF(fis, "normVariance", "trapmf", ...
    [highBreak varianceLimit varianceLimit], Name="Yuksek");
end
