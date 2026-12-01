# Proje İlerleme Durumu

Son güncelleme: 01.12.2026

`[x]` tamamlandı, `[ ]` yapılacak. Yol haritasının tamamı [CLAUDE.md](CLAUDE.md) dosyasında.

## Kaldığımız yer

**Bulanık CFAR: girişler (onaylandı) ve giriş üyelik fonksiyonları hazır (`fis/addCfarInputs.m`, testler 28/28).**
Sıradaki iş: kural tabanı ve çıkış tasarımı (iki seçenek: eşik düzeltmesi / CA-OS ağırlığı). Giriş ve üyelik fonksiyonu adımı pushlandı.

## 0. Proje iskeleti
- [x] Klasör yapısı, `.gitignore`, README
- [x] `startup.m` ve `src/radarParams.m` (MATLAB'da doğrulandı)
- [x] GitHub'a ilk push
- [x] README'ye yapay zeka notu; Claude'un contributor listesinden kaldırılması

## 1. Sinyal zinciri
- [x] LFM darbesi
- [x] Hedef, AWGN ve clutter (Rayleigh, Weibull, K) simülasyonu
- [x] Matched filter ile darbe sıkıştırma (Taylor/Hamming seçeneği)
- [x] Doppler FFT ve range-Doppler haritası
- [x] Örnek senaryo ve figürler (`exp00_signalChain`, `plot00_signalChain`)
- [x] Testler (8/8 geçti)
- [x] Commit ve push (`e98e85d`)

## 2. Klasik CFAR
- [x] Ortak pencere yardımcıları (`cfarTrainingCells`)
- [x] CA-CFAR (1-D ve 2-D)
- [x] OS-CFAR (1-D ve 2-D)
- [x] Pfa'dan analitik eşik çarpanı (OS için `fzero` ile sayısal çözüm)
- [x] `phased.CFARDetector` ve `phased.CFARDetector2D` ile doğrulama testi
- [x] Testler (toplam 19/19 geçti)
- [x] Tam zincirde korelasyonun Pfa'ya etkisinin ölçülmesi (`exp01_cfarPfa`)
- [x] Örnek sahnede gösterim (`exp02_cfarDemo`)
- [x] Commit ve push

## 3. Bulanık CFAR (Mamdani)
- [x] Eşik kalibrasyonu (`calibrateThresholdFactor`, `exp03_calibrateCfar`): CA ve OS kalibre edildi, bağımsız veride doğrulandı; testler 23/23
- [ ] Bulanık CFAR'ın kalibrasyonu (tasarım bitince)
- [x] Girişlerin seçilmesi: ön/arka ortalama farkı + normalize varyans (`exp04_fuzzyInputs`)
- [x] Giriş üyelik fonksiyonları (`fis/addCfarInputs.m`, `docs/figures/fuzzy_inputMFs.png`)
- [ ] Üyelik fonksiyonları ve kural tabanı (`fis/buildMamdaniCfar.m`, `.fis`)
- [ ] `fuzzyCfar.m` ve testleri
- [ ] İki çıkış seçeneğinin denenmesi (eşik düzeltmesi / CA-OS ağırlığı) ve gerekçeli seçim
- [ ] Üyelik fonksiyonu ve yüzey grafikleri (`docs/figures/`)

## 4. Sugeno ve durulaştırma karşılaştırması
- [ ] `sugfis` sürümü
- [ ] centroid, bisector, MOM, LOM, SOM karşılaştırması
- [ ] Performans ve hesaplama süresi tablosu

## 5. Monte Carlo deneyleri
- [ ] Homojen gürültü
- [ ] Clutter kenarı
- [ ] Çoklu yakın hedef
- [ ] Pd-SNR eğrileri, gerçekleşen Pfa, kenarda yanlış alarm sayısı
- [ ] CA, OS, Fuzzy-Mamdani, Fuzzy-Sugeno karşılaştırması

## 6. App Designer demo
- [ ] Kaydırıcılar (SNR, clutter gücü, kenar konumu, hedef sayısı)
- [ ] Dedektör seçimi, canlı range-Doppler haritası, anlık bulanık çıkış

## 7. Rapor ve sunum
- [ ] Konu ve Önemi
- [ ] Problem
- [ ] Literatür (kaynak künyeleri doğrulanacak)
- [ ] Niçin Bulanık Mantık
- [ ] Bulanık Mantık Tasarımı
- [ ] Deneysel Sonuçlar
- [ ] Genel Sonuç
- [ ] Sunum

## Çalışma notları (sadece bu bilgisayarda, `notlar/`)
- [x] Konu anlatımı PDF'i (`fuzzy_cfar_konu_anlatimi.pdf`)
- [x] Grafik okuma rehberi PDF'i (`grafik_okuma_rehberi.pdf`; CFAR ve kalibrasyon figürleri eklendi)
- [x] Kod rehberi (`kod_rehberi.pdf`) ve soru-cevap (`soru_cevap.pdf`); üretici scriptler `notlar/kaynak/`
- [ ] CFAR ve bulanık tasarım bitince konu anlatımının gerçek tasarım ve sonuçlarla güncellenmesi

## Unutulmaması gerekenler
- **Korelasyon:** sıkıştırma sonrası komşu menzil hücrelerinde gürültü korelasyonu yaklaşık 0.64. Analitik CFAR eşiği bağımsız hücre varsayar.
- **Doppler sızıntısı:** `rangeDoppler` varsayılanı penceresiz. `window="hann"` sızıntıyı azaltıyor, ama SNR kaybettiriyor ve komşu Doppler hücrelerini korelasyonlu yapıyor.
- **SNR ve CNR tanımı:** hedef SNR'ı sıkıştırma öncesi örnek başına, clutter/gürültü oranı sıkıştırma sonrası darbe başına.
- **Henüz commit'lenmeyenler:** yok (01.12.2026 itibarıyla).
- **Kalibrasyon (1e-6, doğrulamada ölçülen/hedef):** 1-D CA 0.91, 1-D OS 1.02, 2-D CA 0.94, 2-D OS 0.89. Çarpanlar `results/exp03_calibration.mat` içinde (git dışı; yoksa `exp03_calibrateCfar` yeniden üretir, yaklaşık 20-25 dakika). `cfarConfig` değişirse yeniden kalibre edilmeli.
- **Ölçülen Pfa (tasarım 1e-6, 1000 CPI):** bağımsız örneklerde tasarımla uyumlu (oran 1.02-1.11). Tam zincirde 1-D: CA 3.9, OS 3.3 katı; 2-D: CA ve OS yaklaşık 1.9 katı.
- **2-D CFAR ve clutter sırtı:** örnek sahnede 2-D dedektörlerin hedef dışı tespitleri sıfır hız çevresinde toplanıyor (zayıf Doppler komşuları arka plan tahminini düşürüyor).
- **MATLAB:** `C:\Program Files\MATLAB\R2026b\bin\matlab.exe` (PATH'te değil).
- **Commit'ler:** Claude ortak yazar satırı eklenmeyecek.
