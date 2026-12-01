# Gerçek Bina Verisi ve Görsel Yerleşim Rehberi

Bu rehber, tarayıcı tabanlı harita editörü ile hazırlanan gerçek bina graf verisinin, kat planı görsellerinin ve bina içi QR kodların uygulamaya nasıl entegre edileceğini açıklar.

## 1. Harita Graf Verisi (`assets/graph_data.json`)

- `tools/map_editor.html` dosyasını tarayıcıda açarak tüm blok ve katların düğümlerini (`nodes`) ve bağlantı kenarlarını (`edges`) işaretleyin.
- Sağ paneldeki **"JSON İndir (graph_data.json)"** butonuyla indirdiğiniz dosyayı doğrudan şu konuma kaydedin:
  - `assets/graph_data.json`
- Uygulama açılışında öncelikli olarak `assets/graph_data.json` dosyasını yükler. Bu dosya henüz eklenmemişse veya boşsa otomatik olarak `assets/mock_graph.json` dosyasına güvenli geçiş (fallback) yapar.

## 2. Kat Planı Görselleri (`assets/floor_plans/`)

- Kat planı görsellerini PNG formatında aşağıdaki adlandırma kuralıyla `assets/floor_plans/` klasörüne yerleştirin:
  - Format: `assets/floor_plans/{blok}_{kat}.png` (blok harfi küçük)
  - Örnekler:
    - `assets/floor_plans/f_0.png` (F Blok Zemin Kat)
    - `assets/floor_plans/c_-1.png` (C Blok Bodrum Kat)
    - `assets/floor_plans/c_0.png` (C Blok Zemin Kat)
    - `assets/floor_plans/c_1.png` (C Blok 1. Kat)
- Görseli henüz eklenmemiş bir kat seçildiğinde uygulama çökmez; otomatik olarak mimari ızgara ve blok/kat filigranı çizer.
- **Önemli:** Görselleri harita editöründe 90° döndürdüyseniz, `assets/floor_plans/` klasörüne koyacağınız görselin de aynı yönde (döndürülmüş) kaydedilmiş olması gerekir; böylece `0.0000 - 1.0000` normalize koordinatlar birebir örtüşür.

## 3. Bina İçi QR Kodlarının Hazırlanması

- Duvarlara, girişlere veya koridorlara asılacak QR kodların içeriğine **özel bir URL veya JSON koymanıza gerek yoktur**.
- QR kodun içine doğrudan ilgili düğümün `qrCode` veya `id` değerini **düz metin (plain text)** olarak basmanız yeterlidir:
  - Örnek `qrCode`: `QR-F-0-ENTRANCE` veya `QR_F_GIRIS`
  - Örnek `id`: `f_0_entrance` veya `c_0_giris`
- Uygulama okunan metni baştaki/sondaki boşluklardan arındırır (`trim`) ve büyük/küçük harf duyarsız olarak hem `node.qrCode` hem de `node.id` alanlarıyla eşleştirir.
