# Proje İlerleme Durumu

Son güncelleme: 02.12.2026

`[x]` tamamlandı, `[ ]` yapılacak. Yol haritasının tamamı [CLAUDE.md](CLAUDE.md) dosyasında.

## Kaldığımız yer

**Monte Carlo tamamlandı (testler 47/47). Sırada: canlı demo (karar bekliyor), rapor ve sunum.**

Özet sonuçlar (ayrıntılar README ve notlarda):
- **Tasarım:** ana sistem B (Mamdani centroid, OS eşiğine dB düzeltmesi); A ve Sugeno karşılaştırma için tutuldu. B'nin homojen kuralı (Azalt -> Aynı) düzeltildi; ilk sürüm `revision=1` ile kurulabiliyor.
- **Sugeno/durulaştırma (`exp09`, `exp10`):** centroid'e göre fark LOM dışında en çok 0.31 dB; evalfis centroid 10.37, Sugeno 0.96 us/hücre.
- **Monte Carlo (`exp11`, tohum 12001/13001):** gerçekleşen Pfa 0.93-1.02 (homojen gürültü); B kenarda OS'den 7-8, CA'dan yaklaşık 4 kat az alarm verir ama tasarımın yine de ~35 katı; kenar yakınında OS'nin 3.2-4.2 dB gerisinde.
- **Kontrol:** eşleşen OS + 1.72 dB, yalnız gürültü ve karışan hedefte B'den 1.8-1.9 dB daha kötü; kenar yakınında B'den 1.0-1.5 dB daha iyi.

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
- [x] Bulanık CFAR'ın kalibrasyonu (`exp07_calibrateFuzzy`)
- [x] Girişlerin seçilmesi: ön/arka ortalama farkı + normalize varyans (`exp04_fuzzyInputs`)
- [x] Giriş üyelik fonksiyonları (`fis/addCfarInputs.m`, `docs/figures/fuzzy_inputMFs.png`)
- [x] Üyelik fonksiyonları ve kural tabanı (`fis/buildMamdaniCfar.m`, `.fis`)
- [x] `fuzzyCfar.m` ve testleri
- [x] İki çıkış seçeneğinin denenmesi (`exp08_compareOutputs`)
- [x] Gerekçeli seçim: B (OS eşiğine düzeltme)
- [x] Üyelik fonksiyonu ve yüzey grafikleri (`docs/figures/`)

## 4. Sugeno ve durulaştırma karşılaştırması
- [x] `sugfis` sürümü (`fis/buildSugenoCfar.m`)
- [x] centroid, bisector, MOM, LOM, SOM karşılaştırması
- [x] Performans ve hesaplama süresi tablosu
- [x] Commit ve push

## 5. Monte Carlo deneyleri
- [x] Homojen gürültü
- [x] Clutter kenarı
- [x] Çoklu yakın hedef
- [x] Pd-SNR eğrileri, gerçekleşen Pfa, kenarda yanlış alarm sayısı
- [x] CA, OS, Fuzzy-Mamdani, Fuzzy-Sugeno karşılaştırması (+ OS yükseltme kontrolü)
- [x] Commit ve push

## 6. App Designer demo
- [ ] Kaydırıcılar (SNR, clutter gücü, kenar konumu, hedef sayısı)
- [ ] Dedektör seçimi, canlı range-Doppler haritası, anlık bulanık çıkış

**Demo notları (02.12.2026, kararlaştırılmadı; Monte Carlo bittikten sonra ele alınacak):**
- Öneri: sol tarafta range-Doppler haritası (gerçek hedefler + tespitler); sağ tarafta tıklanan hücrenin iç yüzü (eğitim hücreleri, D ve V, bulanık çıkış, CA/OS/bulanık eşikler).
- Kontroller: SNR, clutter gücü, kenar konumu, hedef sayısı; dedektör seçimi (CA, OS, bulanık A, bulanık B Mamdani, Sugeno); "yeni rastgele veri" ve hazır senaryo düğmeleri.
- Gösteri akışı fikri: yalnız gürültü -> clutter kenarı (CA/OS yanlış alarm, B az) -> karışan hedef (CA kaçırır) -> kenar yakınında zayıf hedef (B'nin bedeli de gösterilsin).
- Sınırlar: sunum bilgisayarında MATLAB ve Fuzzy Logic Toolbox gerekir; tepki süresi ölçülmedi (yavaşsa pencere küçültülür, tek CPI); `results/` git'e girmediği için kalibrasyon sabitleri küçük bir dosya olarak repoya konmalı; yedek olarak ekran kaydı ve hazır ekran görüntüleri.
- Biçim: CLAUDE.md `.mlapp` diyor; VS Code'dan kodla yazılan `.m` uygulaması öneriliyor (`.mlapp` yalnız MATLAB'da düzenlenir).
- Kullanıcıya sorulacaklar: (1) `.m` uygulaması mı `.mlapp` mı, (2) önerilen kapsam yeterli mi, (3) sunumda demo için kaç dakika var?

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
- [x] Grafik okuma rehberi PDF'i (`grafik_okuma_rehberi.pdf`; sunum sırasıyla figür 1-20; numaralı kopyalar `results/figures/sunum_sirasi/`)
- [x] Kod rehberi (`kod_rehberi.pdf`) ve soru-cevap (`soru_cevap.pdf`); üretici scriptler `notlar/kaynak/`
- [x] Konu anlatımının gerçek Mamdani tasarımı ve sonuçlarıyla güncellenmesi
- [x] Sugeno ve durulaştırma sonuçlarının notlara eklenmesi
- [x] Monte Carlo sonuçlarının notlara eklenmesi

## Unutulmaması gerekenler
- **Korelasyon:** sıkıştırma sonrası komşu menzil hücrelerinde gürültü korelasyonu yaklaşık 0.64. Analitik CFAR eşiği bağımsız hücre varsayar.
- **Doppler sızıntısı:** `rangeDoppler` varsayılanı penceresiz. `window="hann"` sızıntıyı azaltıyor, ama SNR kaybettiriyor ve komşu Doppler hücrelerini korelasyonlu yapıyor.
- **SNR ve CNR tanımı:** hedef SNR'ı sıkıştırma öncesi örnek başına, clutter/gürültü oranı sıkıştırma sonrası darbe başına.
- **Henüz commit'lenmeyenler:** yok (02.12.2026 itibarıyla).
- **Kalibrasyon (1e-6, doğrulamada ölçülen/hedef):** 1-D CA 0.91, 1-D OS 1.02, 2-D CA 0.94, 2-D OS 0.89. Çarpanlar `results/exp03_calibration.mat` içinde (git dışı; yoksa `exp03_calibrateCfar` yeniden üretir, yaklaşık 20-25 dakika). `cfarConfig` değişirse yeniden kalibre edilmeli.
- **Ölçülen Pfa (tasarım 1e-6, 1000 CPI):** bağımsız örneklerde tasarımla uyumlu (oran 1.02-1.11). Tam zincirde 1-D: CA 3.9, OS 3.3 katı; 2-D: CA ve OS yaklaşık 1.9 katı.
- **2-D CFAR ve clutter sırtı:** örnek sahnede 2-D dedektörlerin hedef dışı tespitleri sıfır hız çevresinde toplanıyor (zayıf Doppler komşuları arka plan tahminini düşürüyor).
- **MATLAB:** `C:\Program Files\MATLAB\R2026b\bin\matlab.exe` (PATH'te değil).
- **Commit'ler:** Claude ortak yazar satırı eklenmeyecek.
