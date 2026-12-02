%% SUNUMKOMUTLARI Sunumda "MATLAB üzerinden göster" denirse bölüm bölüm çalıştırılır.
%   Bu dosyayı MATLAB editöründe aç; imleci bir bölüme koyup Ctrl+Enter
%   (Bölümü Çalıştır) ile sırayla ilerle. Her bölüm kendi başına çalışır.
%
%   Hoca şunu isterse                         -> bölüm
%   ------------------------------------------------------------------
%   "Canlı demoyu göster"                     -> 1
%   "Parametreler nerede tanımlı?"            -> 2
%   "CA-CFAR / OS-CFAR kodu nerede?"          -> 3
%   "Üyelik fonksiyonlarını göster"           -> 4
%   "Kuralları ve kural görünümünü göster"    -> 4, 5
%   "Karar yüzeyini göster"                   -> 5
%   "Bu girişte çıkış ne olur?"               -> 6
%   "Sugeno'yu göster"                        -> 7
%   "Testler çalışıyor mu?"                   -> 8
%   "Sonuç tabloları ve grafikler"            -> 9
%   "Kalibrasyon çarpanları"                  -> 10
%
%   Önce bir kez (MATLAB'ı açınca): bölüm 0. Demo uygulaması ilk açılışta
%   10-20 saniye sürebilir; sunumdan önce bir kez açıp kapatmak iyi olur.

%% 0. Hazırlık (MATLAB'ı açınca bir kez)
cd(fileparts(fileparts(mfilename('fullpath'))));    % repo köküne geç
startup

%% 1. Canlı demo
app = FuzzyCfarDemo;
% Senaryo düğmeleri uygulamada. Komutla da çağrılabilir:
%   app.loadScenario(2)     % 1 Yalnız gürültü, 2 Clutter kenarı,
%                           % 3 Karışan hedef, 4 Kenar yanında hedef
%   app.runTrials(30)       % 30 deneme: seyrek olayları (kenar alarmı) gösterir
% İpucu: haritada bir hücreye tıkla; sağda o hücrenin eşikleri ve bulanık
% çıkışı görünür.

%% 2. Radar parametreleri (tek yerde)
edit radarParams
params = radarParams()

%% 3. CA-CFAR ve OS-CFAR kodu
edit caCfar          % ortalama tabanlı dedektör
edit osCfar          % sıralama tabanlı dedektör
help caCfar          % giriş/çıkış açıklaması
edit cfarTrainingCells   % eğitim ve koruma hücreleri

%% 4. Bulanık sistem: girişler, kümeler, kurallar
fis = buildMamdaniCfar("correction");          % ana sistem (B)
figure('Name', 'Giriş 1: ön/arka farkı'); plotmf(fis, 'input', 1)
figure('Name', 'Giriş 2: normalize varyans'); plotmf(fis, 'input', 2)
figure('Name', 'Çıkış: eşik düzeltmesi'); plotmf(fis, 'output', 1)
showrule(fis)                                   % altı kuralı yazdırır

%% 5. Kural görünümü ve karar yüzeyi
ruleview(fis)                                   % girişi kaydırarak kuralların ateşlenmesini göster
figure('Name', 'Karar yüzeyi'); gensurf(fis)
% İsteğe bağlı (tam tasarım penceresi):
%   fuzzyLogicDesigner(fis)
edit buildMamdaniCfar                           % kuralların tanımlandığı dosya

%% 6. Tek bir giriş için çıkarım
% Satırlar: [D (dB), V]. Beklenen: homojen -> 0, kenar -> 3, karışan hedef -> 0
girisler = [1.4 0.8; 10.8 2.7; 13.3 8.9; 4.2 1.4];
etiket = ["Yalnız gürültü"; "Kenarın gürültü tarafı"; "1 karışan hedef"; "Kenarın clutter tarafı"];
cikis = round(evalfis(fis, girisler), 2);
disp(table(etiket, girisler(:, 1), girisler(:, 2), cikis, ...
    'VariableNames', {'Durum', 'D_dB', 'V', 'Eşik_düzeltmesi_dB'}))

%% 7. Sugeno sürümü ve durulaştırma karşılaştırması
sfis = buildSugenoCfar("correction");           % kurallar Mamdani'den kopyalanır
showrule(sfis)
[sistemler, adlar] = cfarVariants();
sonuc = zeros(size(girisler, 1), numel(sistemler));
for k = 1:numel(sistemler)
    sonuc(:, k) = round(evalfis(sistemler{k}, girisler), 2);
end
disp(array2table(sonuc, 'VariableNames', matlab.lang.makeValidName(adlar), ...
    'RowNames', cellstr(etiket)))

%% 8. Testler (yaklaşık 1-2 dakika)
sonuc = runtests('tests');
fprintf('Toplam %d test, geçen %d\n', numel(sonuc), sum([sonuc.Passed]));

%% 9. Monte Carlo sonuç tabloları ve grafikler (results/ dosyaları gerekir)
plot11_monteCarlo        % tabloları yazdırır, figürleri üretir
% Hazır görüntüler: docs/figures/mc_pdCurves.png, mc_tradeoff.png, mc_realizedPfa.png
%   imshow('docs/figures/mc_tradeoff.png')

%% 10. Kalibrasyon çarpanları (fis/demoFactors.mat, tasarım Pfa = 1e-6)
yuk = load('fis/demoFactors.mat');
disp(table(yuk.factors.names.', yuk.factors.value.', ...
    'VariableNames', {'Dedektör', 'Eşik_çarpanı'}))
