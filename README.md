# Fuzzy CFAR Radar

**Radar Hedef Tespitinde Bulanık Mantık Tabanlı Uyarlamalı CFAR**
Bulanık Mantık dersi dönem sonu projesi. MATLAB R2026b (Windows 11).

## Proje açıklaması

Klasik CFAR dedektörleri belirli ortamlarda iyi, diğerlerinde kötü çalışır. CA-CFAR homojen gürültüde en iyisidir, ancak clutter kenarında yanlış alarm üretir ve çoklu hedefte maskelemeye yol açar. OS-CFAR çoklu hedefe dayanıklıdır, ancak homojen ortamda kayıp verir.

Bu projede eğitim hücrelerinin istatistiklerine bakarak eşiği (veya CA/OS ağırlığını) **bulanık çıkarımla uyarlayan** bir CFAR tasarlanacak ve Monte Carlo deneyleriyle klasik yöntemlerle karşılaştırılacaktır. Ayrıca App Designer ile canlı bir demo hazırlanacaktır.

**Durum:** Sinyal zinciri, klasik CFAR dedektörleri (CA, OS) ve eşik kalibrasyonu hazır. Bulanık CFAR, senaryo bazlı Monte Carlo karşılaştırmaları ve demo henüz eklenmedi.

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
├── app/                 # App Designer canlı demo (.mlapp)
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

Gerekli toolbox'lar: Fuzzy Logic, Phased Array System, Signal Processing, DSP System, Statistics and Machine Learning.
