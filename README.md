# Fuzzy CFAR Radar

**Radar Hedef Tespitinde Bulanık Mantık Tabanlı Uyarlamalı CFAR**
Bulanık Mantık dersi dönem sonu projesi. MATLAB R2026b (Windows 11).

## Proje açıklaması

Klasik CFAR dedektörleri belirli ortamlarda iyi, diğerlerinde kötü çalışır. CA-CFAR homojen gürültüde en iyisidir, ancak clutter kenarında yanlış alarm üretir ve çoklu hedefte maskelemeye yol açar. OS-CFAR çoklu hedefe dayanıklıdır, ancak homojen ortamda kayıp verir.

Bu projede eğitim hücrelerinin istatistiklerine bakarak eşiği (veya CA/OS ağırlığını) **bulanık çıkarımla uyarlayan** bir CFAR tasarlanacak ve Monte Carlo deneyleriyle klasik yöntemlerle karşılaştırılacaktır. Ayrıca App Designer ile canlı bir demo hazırlanacaktır.

**Durum:** Proje iskeleti hazır. Sinyal zinciri, CFAR dedektörleri, deneyler ve demo henüz eklenmedi.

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

Gerekli toolbox'lar: Fuzzy Logic, Phased Array System, Signal Processing, DSP System, Statistics and Machine Learning.
