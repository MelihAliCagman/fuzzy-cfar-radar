# Fuzzy CFAR Radar

**Radar Hedef Tespitinde Bulanık Mantık Tabanlı Uyarlamalı CFAR**
Bulanık Mantık dersi dönem sonu projesi. MATLAB R2026b (Windows 11).

## Proje açıklaması

Klasik CFAR dedektörleri belirli ortamlarda iyi, diğerlerinde kötü çalışır. CA-CFAR homojen gürültüde en iyisidir, ancak clutter kenarında yanlış alarm üretir ve çoklu hedefte maskelemeye yol açar. OS-CFAR çoklu hedefe dayanıklıdır, ancak homojen ortamda kayıp verir.

Bu projede eğitim hücrelerinin istatistiklerine bakarak eşiği (veya CA/OS ağırlığını) **bulanık çıkarımla uyarlayan** bir CFAR tasarlanacak ve Monte Carlo deneyleriyle klasik yöntemlerle karşılaştırılacaktır. Ayrıca App Designer ile canlı bir demo hazırlanacaktır.

**Durum:** Sinyal zinciri, klasik CFAR dedektörleri (CA, OS), eşik kalibrasyonu ve Mamdani bulanık CFAR hazır. Sugeno ve durulaştırma karşılaştırması ile kesin Monte Carlo deneyleri de yapıldı. Canlı demo uygulaması da eklendi.

Bu proje yapay zeka ile birlikte geliştirilmiştir.

## Radar parametreleri

Tüm parametreler tek bir yerde, [src/radarParams.m](src/radarParams.m) içinde tanımlıdır. Değerler referans C++ projesi [cfar-radar-pipeline](https://github.com/MelihAliCagman/cfar-radar-pipeline) ile tutarlıdır.

| Parametre | Değer |
|---|---|
| Taşıyıcı frekans `fc` | 10 GHz |
| Bant genişliği `B` (LFM) | 10 MHz |
| Örnekleme `fs` | 20 MHz |
| Darbe süresi `Tp` | 10 µs |
| PRF | 10 kHz |
| Darbe sayısı (CPI) | 64 |
| Hedef Pfa | 1e-6 |

## Klasör yapısı

```
fuzzy-cfar-radar/
├── CLAUDE.md            # proje tanımı, yol haritası ve kod kuralları
├── README.md            # bu dosya
├── .gitignore           # MATLAB için yok sayılan dosyalar
├── startup.m            # proje klasörlerini MATLAB yoluna ekler
├── src/                 # kaynak kod (radarParams.m burada)
│   ├── signal/          # LFM üretimi, hedef/gürültü/clutter, darbe sıkıştırma, range-Doppler
│   ├── cfar/            # CA, OS ve bulanık CFAR ile ortak pencere yardımcıları
│   └── utils/           # çizim ve metrik (Pd/Pfa) yardımcıları
├── fis/                 # .fis dosyaları ve bunları üreten build*.m scriptleri
├── experiments/         # Monte Carlo deney scriptleri (exp01_..., exp02_...)
├── results/             # üretilen .mat ve figürler (git'e girmez)
├── app/                 # canlı demo uygulaması (FuzzyCfarDemo.m) ve sunumKomutlari.m
├── docs/                # rapor, sunum ve rapor figürleri
└── tests/               # matlab.unittest testleri
```

## Nasıl çalıştırılır

1. Depoyu klonlayın:
   ```
   git clone https://github.com/MelihAliCagman/fuzzy-cfar-radar.git
   ```
2. MATLAB'da çalışma klasörünü repo kökü yapın.
3. Komut penceresinde çalıştırın:
   ```matlab
   startup
   p = radarParams()
   ```

### Sinyal zinciri örneği ve testler

`startup` çalıştırdıktan sonra:

```matlab
exp00_signalChain    % örnek senaryo, sonuç: results/exp00_signalChain.mat
plot00_signalChain   % figürler: results/figures/
runtests('tests')    % birim testleri
```

Zincir: `simulateEchoes` (LFM yankıları, AWGN, isteğe bağlı clutter) → `pulseCompress` (matched filter) → `rangeDoppler` (Doppler FFT). Hedef SNR'ı darbe sıkıştırma öncesi örnek başına, clutter/gürültü oranı ise sıkıştırma sonrası darbe başına tanımlıdır.

### Klasik CFAR

`caCfar` ve `osCfar` kare-yasa (güç) verisiyle çalışır; `numTrain` skaler ise 1-D (menzil), iki elemanlı ise 2-D pencere kullanılır.

```matlab
exp02_cfarDemo; plot02_cfarDemo   % örnek sahnede tespitler (önce exp00_signalChain)
exp01_cfarPfa;  plot01_cfarPfa    % gerçekleşen Pfa ölçümü (yaklaşık 15 dakika)
```

Eşik çarpanları bağımsız üstel dağılımlı gürültü varsayar. Bu varsayımla ölçülen Pfa tasarım değeriyle uyumludur. Tam sinyal zincirinde komşu menzil hücreleri korelasyonlu olduğundan, 10<sup>-6</sup> tasarım değerinde gerçekleşen Pfa 1-D pencerede yaklaşık 3.3-3.9 katı, 2-D pencerede yaklaşık 1.9 katıdır.

### Eşik kalibrasyonu

Karşılaştırmaların adil olması için eşik çarpanları, tam sinyal zincirinden geçen hedefsiz homojen gürültüde aynı gerçekleşen Pfa değerine ayarlanır ve ayarda kullanılmayan veride doğrulanır.

```matlab
exp03_calibrateCfar; plot03_calibrateCfar   % yaklaşık 20-25 dakika
```

10<sup>-6</sup> hedefinde doğrulama verisindeki ölçülen/hedef oranı: 1-D CA 0.91, 1-D OS 1.02, 2-D CA 0.94, 2-D OS 0.89 (analitik eşiklerle 3.97, 3.45, 1.76, 1.61). Kalibrasyon pencere ayarlarına (`cfarConfig`) bağlıdır ve clutter kenarında Pfa'nın sabit kalacağını garanti etmez.

### Bulanık CFAR (Mamdani)

İki giriş: ön/arka eğitim penceresi ortalama farkı `D` (dB) ve normalize varyans `V`. Ana sistem OS eşiğine dB düzeltmesi uygular (`correction`):

| D \ V | Düşük | Orta | Yüksek |
|---|---|---|---|
| Küçük | Aynı | Aynı | Aynı |
| Büyük | Artır (+3 dB) | Artır (+3 dB) | Aynı |

İkinci seçenek (`weight`) CA ve OS eşiğini bulanık bir ağırlıkla karıştırır ve karşılaştırma için tutulmuştur.

```matlab
model = fuzzyCfarModel(buildMamdaniCfar("correction"));
[det, threshold] = fuzzyCfar(power, 1e-6, model);   % thresholdFactor verilmezse kalibrasyonsuz
plot05_membershipFunctions; plot06_fuzzyDesign      % tasarım figürleri ve .fis dosyaları
exp07_calibrateFuzzy                                % kalibrasyon
exp08_compareOutputs; plot08_compareOutputs         % karşılaştırma (önce exp03 ve exp07)
```

![Karar haritaları](docs/figures/fuzzy_decisionMaps.png)

**Tasarım geçmişi:** ilk sürümde homojen bölgede eşik 1.5 dB indiriliyordu. Kalibrasyon homojen gürültüde yapıldığından bu indirim bütün eşiklerin yükseltilmesiyle geri alınıyordu. Kural "Aynı" yapıldı ve yeni rastgele veriyle sınandı. İlk sürüm `buildMamdaniCfar("correction", revision=1)` ile kurulabilir.

**Tasarım seçimi deneyinin sonuçları** (1-D, N = 32, tasarım Pfa 1e-6, kalibre eşikler). Pd = 0.5 için gereken SNR (dB, küçük daha iyi):

| Durum | CA | OS | Bulanık (ağırlık) | Bulanık (düzeltme) |
|---|---|---|---|---|
| Homojen | 14.8 | 15.3 | 14.9 | 15.4 |
| 1 karışan hedef | 24.5 | 18.5 | 18.6 | 18.9 |
| 2 karışan hedef | 28.6 | 22.4 | 23.1 | 23.2 |
| Kenar yanı, CNR 10 dB | 21.1 | 20.7 | 20.7 | 23.9 |
| Kenar yanı, CNR 20 dB | 30.0 | 28.6 | 28.6 | 32.7 |

Clutter kenarının clutter tarafında düzeltme sürümü OS'den yaklaşık 4-7 kat, CA'dan yaklaşık 2-4 kat az yanlış alarm verir (alarm sayıları küçük olduğundan oranlar yaklaşıktır; tüm dedektörler tasarım değerinin üstündedir). Karşılığında kenar yakınında tespit kaybı vardır. Yani her koşulda üstün değil, bir takas sunar. Kesin karşılaştırma ayrı Monte Carlo deneyleriyle yapılacaktır.

![Karşılaştırma](docs/figures/fuzzy_comparison.png)

### Sugeno ve durulaştırma karşılaştırması

Aynı girişler ve kurallarla beş Mamdani durulaştırma yöntemi ve sıfırıncı derece Sugeno sürümü (`buildSugenoCfar`, VE = min) ayrı ayrı kalibre edilip aynı veride denendi.

| Sürüm | Centroid'e göre Pd=0.5 SNR farkı (dB, artı kötü) | `evalfis` süresi (µs/hücre) |
|---|---|---|
| centroid | 0 | 10.37 |
| bisector | -0.03 … +0.10 | 10.57 |
| MOM | -0.01 … +0.31 | 10.03 |
| LOM | +0.14 … +0.86 | 10.75 |
| SOM | -0.08 … +0.06 | 10.30 |
| Sugeno | -0.05 … +0.02 | 0.96 |

Ana sistem Mamdani centroid olarak kaldı. LOM dışındaki farklar küçüktür ve tek tohumla ölçülmüştür. Süre bir bilgisayarda `evalfis` ile ölçüldü; dedektör hazır tabloyu okuduğu için bu fark dedektör süresine yansımaz. MATLAB'da `som`/`lom` mutlak değere göre seçim yapar; negatife uzanan çıkış ekseninde LOM düzensiz bir karar yüzeyi üretir.

```matlab
exp09_calibrateVariants                              % kalibrasyon (uzun sürer)
exp10_compareVariants; plot10_compareVariants        % performans ve süre
```

![Karar kesitleri](docs/figures/fuzzy_variantSlices.png)

### Monte Carlo sonuçları

Tasarım kararlarında kullanılmamış tohumlarla: 400 Pd, 4000 clutter kenarı ve 2000 yanlış alarm CPI'ı (1-D, N = 32, tasarım Pfa 1e-6). Kalibrasyon çarpanları bu veride ayarlanmamıştır. Beklentiler koşudan önce `exp11_monteCarlo.m` dosyasına yazıldı.

- **Gerçekleşen Pfa (homojen gürültü):** ölçülen / hedef 1e-4'te 1.00-1.02, 1e-6'da 0.93-0.98 (± 0.14); beş dedektörde de tasarımla uyumlu.
- **Hedef bulma (Pd = 0.5 için SNR, dB):**

| Durum | CA | OS | Bulanık A | Bulanık B (Mamdani) | Bulanık B (Sugeno) |
|---|---|---|---|---|---|
| Yalnız gürültü | 14.82 | 15.34 | 14.87 | 15.43 | 15.42 |
| 1 karışan hedef | 24.56 | 18.51 | 18.60 | 18.90 | 18.91 |
| 2 karışan hedef | 28.71 | 22.52 | 23.14 | 23.21 | 23.15 |
| Kenar yanı, CNR 10 dB | 21.14 | 20.70 | 20.69 | 23.93 | 23.95 |
| Kenar yanı, CNR 20 dB | 30.05 | 28.59 | 28.64 | 32.76 | 32.78 |

- **Kenarın clutter tarafında CPI başına ortalama yanlış alarm (CNR 20 dB):** CA 0.165, OS 0.323, A 0.295, B (Mamdani) 0.041, B (Sugeno) 0.040. B, OS'den 7-8, CA'dan yaklaşık 4 kat az alarm verir; yine de tasarım değerinin yaklaşık 35 katıdır. Kenarda CFAR özelliği sağlanmıyor, yalnız azaltılıyor.
- **Kontrol, OS eşiğini her yerde yükseltmek:** B'nin kenar alarmına eşleşen yükseltme yaklaşık 1.72 dB. Bu noktada yalnız gürültü ve karışan hedeflerde OS + 1.72 dB, B'den 1.8-1.9 dB daha fazla kayıp verir ve homojen Pfa'yı tasarımın yaklaşık yüzde 3'üne düşürür. Kenar yakınında ise B, düz yükseltmeden 1.0-1.5 dB daha kötüdür.

Özet: bulanık B, kenar dışında klasik yöntemlere karşı ayırt edici bir takas sunar, kenarın hemen yanında bedel öder. Mamdani ve Sugeno sürümleri birbirinden ayırt edilemez.

```matlab
exp11_monteCarlo; plot11_monteCarlo   % önce exp03, exp07, exp09; yaklaşık 1 saat
```

![Monte Carlo](docs/figures/mc_pdCurves.png)

![Takas](docs/figures/mc_tradeoff.png)

### Canlı demo

Simülasyon zincirini ve beş dedektörü (CA, OS, bulanık A, bulanık B Mamdani, bulanık B Sugeno) canlı çalıştıran bir uygulama. Kaydırıcılarla hedef SNR'ı, clutter gücü, clutter kenarı konumu ve hedef sayısı değiştirilir; haritada bir hücreye tıklanınca o hücrenin eşikleri ve bulanık çıkışı görünür.

```matlab
startup
app = FuzzyCfarDemo;     % ilk açılış 10-25 saniye sürebilir
app.loadScenario(3)      % 1 yalnız gürültü, 2 clutter kenarı, 3 karışan hedef, 4 kenar yanında hedef
app.runTrials(30)        % 30 deneme: seyrek olayları (kenar alarmı) gösterir
```

Dört hazır senaryo sabit rastgele sayı tohumlarıyla tekrarlanabilir: (1) yalnız gürültü, (2) clutter kenarı, (3) karışan hedef (CA ana hedefi kaçırır), (4) kenarın yanında hedef (bulanık B kaçırır; sistemin bedeli). Demodaki her ekran tek bir rastgele denemedir ve Monte Carlo sonuçlarının yerine geçmez. Kalibrasyon çarpanları `fis/demoFactors.mat` dosyasındadır (`buildDemoFactors` ile yeniden üretilir). `app/sunumKomutlari.m` bölümlere ayrılmış bir komut dosyasıdır (kodu açma, üyelik fonksiyonları, kural görünümü, testler).

Gerekli toolbox'lar: Fuzzy Logic, Phased Array System, Signal Processing, DSP System, Statistics and Machine Learning.
