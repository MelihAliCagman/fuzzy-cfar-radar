# Fuzzy CFAR Radar: Proje Tanımı (Claude Code için)

> Bu dosyayı repo köküne **CLAUDE.md** adıyla koy. Claude Code her oturumda otomatik okur.

## 1. Proje özeti

**Başlık:** Radar Hedef Tespitinde Bulanık Mantık Tabanlı Uyarlamalı CFAR
**Ders:** Bulanık Mantık, dönem sonu projesi
**Araç:** MATLAB R2026b (Windows 11)
**Önerilen repo adı:** `fuzzy-cfar-radar`

Klasik CFAR dedektörleri (CA, OS) belirli ortamlarda iyi, diğerlerinde kötü çalışır: CA-CFAR homojen gürültüde en iyisidir ama clutter kenarında yanlış alarm, çoklu hedefte maskeleme üretir. OS-CFAR çoklu hedefe dayanıklıdır ama homojen ortamda kayıp verir. Bu projede eğitim hücrelerinin istatistiklerine bakarak eşiği (veya CA/OS ağırlığını) **bulanık çıkarımla uyarlayan** bir CFAR tasarlanacak ve Monte Carlo deneyleriyle klasik yöntemlerle karşılaştırılacak. Sunumda App Designer ile canlı demo yapılacak.

### Değerlendirme ölçütleri (rapor bölümleri bunlara göre)
| Bölüm | Puan |
|---|---|
| Konu ve Önemi | 5 |
| Problem | 7.5 |
| Literatür | 7.5 |
| Niçin Bulanık Mantık | 10 |
| **Bulanık Mantık Tasarımı** | **40** |
| **Deneysel Sonuçlar** | **20** |
| Genel Sonuç | 10 |

Ağırlık tasarım ve deneylerde: FIS tasarımı (üyelik fonksiyonları, kural tabanı, çıkarım ve durulaştırma seçimleri) gerekçeli ve görselleştirilmiş olmalı.

### Kurulu toolbox'lar
Fuzzy Logic, Phased Array System, Signal Processing, DSP System, Statistics and Machine Learning (ayrıca Simulink, MATLAB Copilot).

## 2. Radar parametreleri (sabit, değiştirme)
Referans C++ projesiyle tutarlı olmalı: github.com/MelihAliCagman/cfar-radar-pipeline

| Parametre | Değer |
|---|---|
| Taşıyıcı frekans `fc` | 10 GHz |
| Bant genişliği `B` (LFM) | 10 MHz |
| Örnekleme `fs` | 20 MHz |
| Darbe süresi `Tp` | 10 µs |
| PRF | 10 kHz |
| Darbe sayısı (CPI) | 64 |
| Hedef Pfa | 1e-6 |

Tüm parametreler tek bir yerde tanımlanır: `src/radarParams.m` bir struct döndürür, diğer her şey onu kullanır.

## 3. Klasör yapısı

```
fuzzy-cfar-radar/
├── CLAUDE.md            # bu dosya
├── README.md            # proje açıklaması + klasör yapısı
├── .gitignore           # MATLAB
├── startup.m            # addpath(genpath(...)) ile src/, fis/, app/ yolları
├── src/
│   ├── signal/          # LFM üretimi, hedef/gürültü/clutter, darbe sıkıştırma, range-Doppler
│   ├── cfar/            # caCfar.m, osCfar.m, fuzzyCfar.m, ortak pencere yardımcıları
│   └── utils/           # çizim, metrik (Pd/Pfa) yardımcıları
├── fis/                 # .fis dosyaları + bunları üreten build*.m scriptleri
├── experiments/         # Monte Carlo scriptleri (exp01_..., exp02_...)
├── results/             # üretilen .mat ve figürler (git'e girmez, sadece seçilmiş figürler docs/'a)
├── app/                 # App Designer canlı demo (.mlapp)
├── docs/                # rapor, sunum, rapor figürleri
└── tests/               # matlab.unittest testleri
```

## 4. Claude Code için ilk görev
1. Yukarıdaki klasör yapısını oluştur (boş klasörlere `.gitkeep`).
2. MATLAB için `.gitignore` yaz (`*.asv`, `*.autosave`, `*.mex*`, `slprj/`, `codegen/`, `*.slxc`, `results/`, `*.mat` hariç `fis/` altındakiler gerekirse).
3. `README.md` yaz: proje açıklaması (Bölüm 1 özeti), radar parametreleri tablosu, klasör yapısı ağacı ve her klasörün tek satırlık açıklaması, "Nasıl çalıştırılır" (MATLAB'da repo kökünde `startup` çalıştır).
4. `startup.m` ve `src/radarParams.m` dosyalarını oluştur.
5. İlk commit: `chore: proje iskeleti`.

## 5. Yol haritası (her adım bir commit)
1. **Sinyal zinciri:** LFM darbe üretimi, hedef(ler) + AWGN (+ opsiyonel K-dağılımlı/Weibull clutter), matched filter ile darbe sıkıştırma, Doppler FFT ile range-Doppler haritası. Figür: sıkıştırılmış darbe ve RD haritası.
2. **Klasik CFAR:** 1-D ve 2-D CA-CFAR ve OS-CFAR (koruma + eğitim hücreleri). Eşik çarpanı Pfa'dan analitik hesaplanır. `phased.CFARDetector` ile sonuç doğrulaması (test).
3. **Bulanık CFAR (Mamdani):**
   - Girişler: ön/arka eğitim penceresi ortalama oranı (clutter kenarı göstergesi), eğitim hücreleri normalize varyansı/yerel gürültü seviyesi (girişim hedef göstergesi).
   - Çıkış: eşik çarpanı düzeltmesi **veya** CA/OS ağırlığı `w` (eşik = w·T_CA + (1-w)·T_OS). İkisini de dene, raporda gerekçeyle birini seç.
   - Üyelik fonksiyonları ve kurallar `fis/buildMamdaniCfar.m` içinde kodla tanımlanır (`mamfis`, `addInput`, `addMF`, `addRule`), `.fis` olarak da kaydedilir. Yüzey ve MF grafikleri `docs/figures/`.
4. **Sugeno ve durulaştırma karşılaştırması:** Aynı kural tabanının `sugfis` versiyonu; Mamdani için centroid, bisector, MOM, LOM, SOM. Performans ve hesaplama süresi tablosu.
5. **Monte Carlo deneyleri:** Senaryolar: (a) homojen gürültü, (b) clutter kenarı, (c) çoklu yakın hedef. Pd–SNR eğrileri, gerçekleşen Pfa, clutter kenarında yanlış alarm sayısı. CA, OS, Fuzzy-Mamdani, Fuzzy-Sugeno karşılaştırması. Sabit `rng` tohumu.
6. **App Designer demo:** SNR, clutter gücü, clutter kenarı konumu, hedef sayısı kaydırıcıları; seçilebilir dedektör; canlı RD haritası ve tespitler, anlık bulanık çıkış değeri.
7. **Rapor ve sunum:** Değerlendirme ölçütlerindeki bölüm sırasıyla `docs/` içinde.

## 6. Kod stili ve kurallar
- Fonksiyon adları camelCase (`caCfar`, `lfmPulse`), script adları önekli (`exp01_homogeneous.m`).
- Her fonksiyonun başında H1 satırı + giriş/çıkış açıklaması (`help` ile okunabilir). Açıklamalar Türkçe olabilir, isimler İngilizce.
- `arguments` bloğu ile giriş doğrulaması.
- Döngü yerine vektörizasyon; Monte Carlo'da gerekirse `parfor`.
- Sabit sayılar koda gömülmez: `radarParams` ya da fonksiyon argümanı.
- Her deney scripti sonuçlarını `results/` altına `.mat` olarak kaydeder, figürleri ayrı bir çizim scripti üretir.
- Figürler: eksen etiketleri ve birimler, `exportgraphics(..., 'Resolution', 300)`.
- Her yeni CFAR fonksiyonu için `tests/` altında en az bir test (bilinen hedef tespit edilir, homojen gürültüde Pfa yaklaşık hedefe yakın).
- Commit mesajları kısa ve Türkçe/İngilizce tutarlı: `feat:`, `fix:`, `exp:`, `docs:`.

## 7. Çalışma düzeni
Kod VS Code'da (Claude Code ile) yazılır, **çalıştırma ve figür kontrolü MATLAB masaüstü uygulamasında** yapılır. Aynı klasörü iki tarafta açmak yeterli. App Designer (`.mlapp`) sadece MATLAB içinde düzenlenir.
