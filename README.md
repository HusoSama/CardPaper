# CardPaper

CardPaper, Hyprland için klavye odaklı bir duvar kâğıdı seçicisidir. Görselleri yatay kartlar halinde gösterir ve awww ile önizler.

## Bağımlılıklar

- Hyprland oturumu
- Quickshell (`qs`) ve onunla uyumlu Qt 6 kurulumu. Geliştirmede noctalia-qs kullanılıyor.
- `awww` ve çalışan `awww-daemon`
- `find`, `timeout` ve `/bin/sh`

## Çalıştırma

`awww query` komutuyla daemon’a erişebildiğinizi doğrulayın. Daemon kapalıysa ayrı bir terminalde `awww-daemon` çalıştırın. Proje kök dizininde aşağıdaki komutla CardPaper’ı açın.

```sh
qs -p .
```

| Girdi | İşlem |
| --- | --- |
| Sol ve sağ ok, fare tekerleği veya karta tıklama | Duvar kâğıdı seç |
| Enter | Seçimi uygula ve çık |
| Escape | Başlangıç görselini geri yükle ve çık |

Başlangıç görseli sorgulanamazsa CardPaper canlı önizlemeyi kapatır. Enter seçimi uygulamayı dener, Escape doğrudan çıkar. Başarısız uygulama veya geri yükleme komutu terminalde hata gösterir ve kontrolleri yeniden açar.

## Yapılandırma

[`config/cardpaper.conf`](config/cardpaper.conf) dosyasında `general.wallpaper_path` için görsel klasörünüzü belirtin. JPG, JPEG, PNG ve WebP dosyaları taranır. `recursive_scan` alt klasörleri, `live_preview` gezinme sırasında önizlemeyi, `loop` listenin başı ile sonu arasında geçişi yönetir. Kart boyutları, animasyon süreleri ve awww geçişi aynı dosyadan ayarlanabilir.

CardPaper şu anda tek monitör kullanımı için geliştiriliyor. Hyprland blur kuralları yerel compositor yapılandırmasına bağlıdır. Sürüm durumu ve bilinen sınırlamalar için [PROJECT_STATUS.md](PROJECT_STATUS.md) dosyasına bakın.
