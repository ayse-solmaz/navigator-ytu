# Gerçek Bina Verisi ve Kat Planı Yerleşim Rehberi

Bu rehber, **Elektrik-Elektronik Fakültesi** çevrimdışı iç mekan navigasyon uygulamasının gerçek veri ve kat planı görsel yapısını açıklar.

## 1. Harita Graf Verisi (`assets/data/graph_data.json`)

- `tools/map_editor.html` aracından dışa aktardığınız dosyayı doğrudan şu konuma kaydedin:
  - `assets/data/graph_data.json`
- Bina mimarisi:
  - 5 kat: `-1` (Bodrum Kat), `0` (Zemin Kat), `1` (1. Kat), `2` (2. Kat), `3` (3. Kat).
  - Üstten alta 4 blok: **D** (Bilgisayar Müh.), **C** (Elektrik Müh.), **B** (Elektronik ve Haberleşme Müh.), **A** (Kontrol ve Otomasyon Müh.).
  - Ortak Ana Galeri (`-1` ve `0`. katlar): Bodrum Kat `-1`'de `İdari Birimler`, `Dekanlık`, `Fakülte Ana Girişi (-1. Kat)` (`F_M1_ANA_GIRIS`) ve `Konferans Salonu` bulunur.
  - Blok dış girişleri yalnızca Zemin Kat `0`'dadır (`D_0_GIRIS`, `C_0_GIRIS`, `B_0_GIRIS`, `A_0_GIRIS`).

## 2. Kat Planı Görselleri (`assets/maps/`)

- Her kat tüm 4 bloğu ve ortak ana galeriyi tek 2400×1600 görselde gösterir:
  - `assets/maps/floor_-1.png` (Bodrum Kat -1)
  - `assets/maps/floor_0.png` (Zemin Kat 0)
  - `assets/maps/floor_1.png` (1. Kat)
  - `assets/maps/floor_2.png` (2. Kat)
  - `assets/maps/floor_3.png` (3. Kat)
- Görsel dosyası henüz eklenmemişse uygulama çökmeden vektörel mimari kat planını çizer.

## 3. Bina İçi QR Kodları

- QR kod içine doğrudan düğümün `qr_code` veya `id` değerini düz metin olarak basmanız yeterlidir (ör: `QR_F_M1_ANA_GIRIS` veya `F_M1_ANA_GIRIS`).
