# Proje İlerleme Durumu

Son güncelleme: 02.12.2026

`[x]` tamamlandı, `[ ]` yapılacak. Yol haritasının tamamı [CLAUDE.md](CLAUDE.md) dosyasında.

## Kaldığımız yer

**Rapor taslağı yazıldı (Word, IEEE biçimi, 14 sayfa). Sırada: raporun gözden geçirilmesi ve sunum.**
Canlı demo uygulaması da hazır (testler 53/53); demonun elle denenmesi hâlâ açık.

- **Demo:** `app/FuzzyCfarDemo.m` (kodla yazılmış uifigure), çekirdek `demoScene`, `demoDetectors`, `demoEvaluate`; "MATLAB'dan göster" için `app/sunumKomutlari.m` (bölüm bölüm). Kılavuz: `notlar/demo_rehberi.pdf`. Kalibrasyon çarpanları `fis/demoFactors.mat`.
- **Hazır senaryolar (sabit tohum):** 1 yalnız gürültü; 2 clutter kenarı + 30 deneme (kenar alarmı CA 3, OS 6, A 5, B 1, Sugeno 1); 3 karışan hedef (CA kaçırır); 4 kenar yanında hedef (B kaçırır).
- **Dikkat:** demodaki her ekran tek denemedir; 30 denemelik alarm sayıları oynak (başka tohumlarda oran 2-6 kat). Demo hattı hedefsiz 300 denemede Monte Carlo ile aynı düzeyde kenar alarmı verdi (CA 0.20, OS 0.40, B 0.067 alarm/CPI; Monte Carlo 0.165, 0.32, 0.04).
- **Sınır:** 3 güçlü komşu hedefte hiçbir dedektör ana hedefi bulamaz (OS kapasitesi aşılıyor).
- **Önceki sonuçlar (ayrıntı README ve notlarda):** ana sistem B (Mamdani centroid, OS eşiğine dB düzeltmesi); Sugeno/durulaştırma farkı LOM dışında en çok 0.31 dB; Monte Carlo: gerçekleşen Pfa 0.93-1.02 (homojen), B kenarda OS'den 7-8 kat az alarm (tasarımın yine de ~35 katı), kenar yakınında OS'nin 3.2-4.2 dB gerisinde; eşleşen OS + 1.72 dB kenar dışında B'den 1.8-1.9 dB kötü, kenar yakınında B'den 1.0-1.5 dB iyi.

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
- [x] Kaydırıcılar (SNR, clutter gücü, kenar konumu, hedef sayısı)
- [x] Dedektör seçimi, canlı range-Doppler haritası, anlık bulanık çıkış (kodla yazılan `.m` uygulaması)
- [x] "MATLAB'dan göster" komut dosyası (`app/sunumKomutlari.m`) ve demo kılavuzu
- [x] Commit ve push
- [ ] Demonun kullanıcı tarafından MATLAB'da elle denenmesi (fare tıklaması, kaydırıcılar)

**Karar (02.12.2026):** demo kodla yazılan `.m` uygulaması olarak yapıldı; hoca MATLAB'dan göster derse `app/sunumKomutlari.m` kullanılır. Demo süresi için kesin bir cevap alınmadı; kılavuz 3-5 dakika varsayar.

## 7. Rapor ve sunum
Rapor: `docs/Rapor_Bulanik_CFAR.docx` (Word; kapak ayrı, geri kalanı IEEE biçiminde iki sütun, 14 sayfa; taslak, kullanıcı gözden geçirecek). Kapakta öğrenci no ve öğretim üyesi olduğu için `.gitignore`'a eklendi, GitHub'a gitmez. Üretici betik yerel: `notlar/kaynak/make_rapor.js` (eski tek sütunlu sürüm `make_rapor_v1.js`).
- [x] Özet, Konu ve Önemi
- [x] Problem
- [x] Literatür (9 kaynak internetten doğrulandı; Gandhi-Kassam ve Smith-Varshney için sayfa aralıkları doğrulanamadığından verilmedi)
- [x] Niçin Bulanık Mantık
- [x] Bulanık Mantık Tasarımı
- [x] Deneysel Sonuçlar
- [x] Genel Sonuç
- [ ] Raporun kullanıcı tarafından okunup düzeltilmesi (kapak bilgileri, dil, vurgular)
- [ ] Gandhi-Kassam ve Smith-Varshney sayfa aralıklarının IEEE Xplore'dan eklenmesi
- [ ] Commit ve push
- [x] Sunum taslağı: `docs/Sunum_Bulanik_CFAR.pptx` (PowerPoint, 13 ana + 3 yedek slayt, her slaytta konuşmacı notu; 15 dk planı: demo 3.5 dk). İlk slaytta öğrenci no olduğu için `.gitignore`'da. Üretici betik yerel: `notlar/kaynak/make_sunum.js`.
- [ ] Sunumun PowerPoint'te açılıp grafiklerin ve düzenin kullanıcı tarafından kontrolü (bu bilgisayarda PowerPoint 2007 dosyayı otomasyonla açmadı; düzen yaklaşık önizlemeyle denetlendi)
- [ ] Sunum provası (süre, demo)

## Çalışma notları (sadece bu bilgisayarda, `notlar/`)
- [x] Konu anlatımı PDF'i (`fuzzy_cfar_konu_anlatimi.pdf`)
- [x] Grafik okuma rehberi PDF'i (`grafik_okuma_rehberi.pdf`; sunum sırasıyla figür 1-20; numaralı kopyalar `results/figures/sunum_sirasi/`)
- [x] Kod rehberi (`kod_rehberi.pdf`) ve soru-cevap (`soru_cevap.pdf`); üretici scriptler `notlar/kaynak/`
- [x] Demo kılavuzu (`demo_rehberi.pdf`): senaryolar, konuşma metni, MATLAB'dan gösterme, sorun giderme
- [x] Konu anlatımının gerçek Mamdani tasarımı ve sonuçlarıyla güncellenmesi
- [x] Sugeno ve durulaştırma sonuçlarının notlara eklenmesi
- [x] Monte Carlo sonuçlarının notlara eklenmesi

## Unutulmaması gerekenler
- **Korelasyon:** sıkıştırma sonrası komşu menzil hücrelerinde gürültü korelasyonu yaklaşık 0.64. Analitik CFAR eşiği bağımsız hücre varsayar.
- **Doppler sızıntısı:** `rangeDoppler` varsayılanı penceresiz. `window="hann"` sızıntıyı azaltıyor, ama SNR kaybettiriyor ve komşu Doppler hücrelerini korelasyonlu yapıyor.
- **SNR ve CNR tanımı:** hedef SNR'ı sıkıştırma öncesi örnek başına, clutter/gürültü oranı sıkıştırma sonrası darbe başına.
- **Henüz commit'lenmeyenler:** rapor şekilleri (docs/figures/); rapor dosyasının kendisi bilerek git dışı (02.12.2026 itibarıyla).
- **Demo:** arayüz arka planda çalıştırılıp ekran görüntüleriyle doğrulandı; fare tıklaması ve kaydırıcılar elle denenmedi.
- **Kalibrasyon (1e-6, doğrulamada ölçülen/hedef):** 1-D CA 0.91, 1-D OS 1.02, 2-D CA 0.94, 2-D OS 0.89. Çarpanlar `results/exp03_calibration.mat` içinde (git dışı; yoksa `exp03_calibrateCfar` yeniden üretir, yaklaşık 20-25 dakika). `cfarConfig` değişirse yeniden kalibre edilmeli.
- **Ölçülen Pfa (tasarım 1e-6, 1000 CPI):** bağımsız örneklerde tasarımla uyumlu (oran 1.02-1.11). Tam zincirde 1-D: CA 3.9, OS 3.3 katı; 2-D: CA ve OS yaklaşık 1.9 katı.
- **2-D CFAR ve clutter sırtı:** örnek sahnede 2-D dedektörlerin hedef dışı tespitleri sıfır hız çevresinde toplanıyor (zayıf Doppler komşuları arka plan tahminini düşürüyor).
- **MATLAB:** `C:\Program Files\MATLAB\R2026b\bin\matlab.exe` (PATH'te değil).
- **Commit'ler:** Claude ortak yazar satırı eklenmeyecek.
