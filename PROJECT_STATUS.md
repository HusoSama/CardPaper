# CardPaper — Proje Durumu ve Yol Haritası

**Son güncelleme:** 2 Aralık 2026  
**Durum:** v0.1.0 kararlılık çalışması sürüyor

## 1. Projenin amacı

CardPaper, Hyprland için geliştirilen, açık kaynaklı ve klavye odaklı bir wallpaper yöneticisidir. Kullanıcıların duvar kâğıtlarını yatay bir kart carousel'i üzerinden hızlıca önizlemesini, seçmesini veya değişiklikleri iptal etmesini sağlar.

Tasarımın temel prensibi sade bir arayüzdür: başlık, metin ve gereksiz butonlar yerine doğrudan wallpaper kartları gösterilir. İlk hedef Hyprland olsa da backend mimarisi ileride farklı wallpaper sağlayıcılarına genişletilebilecek şekilde ayrılmıştır.

## 2. Teknolojiler

| Teknoloji | Kullanım amacı |
|---|---|
| QML / Qt Quick | Arayüz, bileşenler ve animasyonlar |
| JavaScript | Config ayrıştırma ve uygulama mantığı |
| Quickshell (noctalia-qs) | Wayland overlay ve sistem süreçleri |
| awww | Wallpaper değiştirme ve mevcut wallpaper sorgulama |
| Hyprland | Layer shell, blur ve ileride global keybind |
| Git | Sürüm kontrolü |

Geliştirme ortamı: CachyOS, Hyprland 0.57.2, noctalia-qs 0.0.12 ve awww 0.12.1. Bu sürümler geliştirme sırasında kullanılan sürümlerdir; minimum desteklenen sürümler henüz belirlenmedi.

## 3. Dosya yapısı

```text
CardPaper/
├── shell.qml
├── components/
│   ├── Carousel.qml
│   └── WallpaperCard.qml
├── services/
│   ├── ConfigService.qml
│   ├── ConfigParser.js
│   └── WallpaperService.qml
├── backends/
│   └── AwwwBackend.qml
├── config/
│   └── cardpaper.conf
├── scripts/
├── assets/
├── README.md
├── LICENSE
├── .gitignore
└── PROJECT_STATUS.md
```

- `shell.qml`: Overlay oluşturur ve bileşenleri birbirine bağlar.
- `Carousel.qml`: Kart seçimi, navigasyon, animasyon ve kullanıcı olaylarını yönetir.
- `WallpaperCard.qml`: Görsel, yuvarlatılmış köşeler, ölçek ve rotasyon.
- `ConfigService.qml`: Config dosyasını okur ve değişiklikleri takip eder.
- `ConfigParser.js`: Hyprland benzeri config sözdizimini JavaScript nesnesine dönüştürür.
- `WallpaperService.qml`: Wallpaper taraması ve backend ile arayüz arasındaki bağlantı.
- `AwwwBackend.qml`: awww komutları, başlangıç wallpaper'ı, bekleyen istek ve onay/iptal işlemleri.

## 4. Tamamlanan ve test edilen özellikler

### Arayüz
- [x] Ekran genişliğini kaplayan, dikeyde ortalanmış overlay.
- [x] Varsayılan olarak ekran yüksekliğinin %60'ını kullanma.
- [x] Yatay wallpaper carousel'i.
- [x] Merkez kartın büyük ve düz, yan kartların eğimli görünmesi.
- [x] Yuvarlatılmış kart köşeleri ve görsel maskeleme.
- [x] Konum, ölçek ve rotasyon animasyonları.
- [x] Hyprland layer rule üzerinden arka plan blur'u.

### Kontroller
- [x] Sağ ve sol yön tuşlarıyla gezinme.
- [x] Mouse scroll ile gezinme.
- [x] Kartlara tıklayarak seçim yapma.
- [x] Hızlı girişleri sınırlayan navigasyon ve scroll cooldown.
- [x] Config üzerinden açılıp kapatılabilen döngüsel gezinme.
- [x] Enter ile seçimi onaylama ve uygulamayı kapatma.
- [x] Escape ile başlangıç wallpaper'ını geri yükleme ve kapatma.
- [x] Kapanış sırasında yeni navigasyon girişlerini kilitleme.

### Wallpaper ve backend
- [x] Belirlenen klasörde wallpaper tarama.
- [x] Alt klasörleri isteğe bağlı tarama.
- [x] JPG, JPEG, PNG ve WebP uzantılarını tarama.
- [x] awww ile canlı wallpaper önizleme.
- [x] Canlı önizlemeyi config üzerinden kapatma.
- [x] Açılışta `awww query` ile mevcut wallpaper'ı kaydetme.
- [x] Mevcut wallpaper taranan klasördeyse ilgili kartı otomatik seçme.
- [x] Backend meşgulken son wallpaper isteğini bekletme (latest-wins).
- [x] Onay veya geri yükleme komutu başarıyla sonuçlanınca kapanma.

### Config
- [x] Hyprland tarzı `.conf` sözdizimi.
- [x] Boolean, sayı ve string değerlerini ayrıştırma.
- [x] Config dosyasını izleme ve hot reload.
- [x] Kart boyutu, aralık, rotasyon, ölçek, animasyon ve scroll ayarları.

## 5. Mimari ve veri akışı

```text
Kullanıcı girdisi
    ↓
Carousel.qml (signal)
    ↓
shell.qml
    ↓
WallpaperService.qml
    ↓
AwwwBackend.qml
    ↓
awww → Masaüstü wallpaper'ı
```

Carousel doğrudan awww komutu çalıştırmaz. Backend işlemleri ayrı tutulur. ConfigService ise ayarları okuyarak ilgili bileşenlere aktarır. Bu ayrım ileride yeni backend eklemeyi kolaylaştırır; henüz dinamik backend seçimi uygulanmış değildir.

## 6. Config referansı

Aşağıdaki örnek geliştirme sırasında belirlenen temel değerleri gösterir. Yerel dosyadaki son değerler farklı olabilir.

```ini
general {
    wallpaper_path = ~/Pictures/Wallpaper
    recursive_scan = true
    live_preview = true
    loop = false
}
appearance {
    overlay_height = 60
    background_opacity = 0.0
    blur_enabled = true
    blur_size = 6
    blur_fade = 20
}
cards {
    width = 240
    height = 360
    spacing = 60
    border_radius = 16
    rotation = 8
    selected_scale = 1.2
    visible_count = 5
}
animations {
    enabled = true
    duration = 350
}
controls {
    scroll_delay = 350
}
backend {
    provider = awww
    transition_type = fade
    transition_duration = 350
}
```

**Henüz işlevsel olmayan ayarlar:** `background_opacity`, `blur_enabled`, `blur_size`, `blur_fade`, `provider`. Blur şu anda Hyprland üzerinden yönetiliyor. Eksik ya da geçersiz etkin ayarlar kod içindeki varsayılanlara döner. Dosya yoksa döngü açık, animasyon ve kaydırma gecikmesi 250 ms olur. Animasyon ve backend geçiş süreleri milisaniye cinsinden; backend değeri awww için saniyeye çevriliyor.

## 7. Yol haritası

### Aşama 1 — Kararlılık (öncelikli)
- [x] Mevcut `failed` bağlantısını kaynakta doğrula ve başarısız onaydan sonra kontrollerin yeniden açılmasını test et.
- [x] `awww query` başarısız olduğunda uygulamanın kilitlenmesini önle; güvenli çıkış sağla.
- [x] awww kurulu değilse veya daemon çalışmıyorsa hata yönetimi.
- [x] Boş, geçersiz veya erişilemeyen wallpaper klasörlerini yönet.
- [x] Tarama sırasında config değişirse yeniden tarama isteğini kaybetme.
- [x] Wallpaper listesi değiştiğinde seçili indeksi güvenli şekilde güncelle.
- [x] Config değerlerini doğrula ve varsayılanları merkezileştir.
- [ ] Qt / noctalia-qs sürüm uyumsuzluğunu çöz.

### Aşama 2 — Performans ve görünüm
- [x] Görsel ve maske bileşenlerini yalnızca görünür kartlar ve her iki yandaki bir komşu için yükle. Liste, her dosya için hafif bir Loader tutar.
- [x] Çift `visible_count` değerinde görünür kart sayısını sınırla. Ek kart sağ tarafta gösterilir.
- [ ] Döngü geçişinde kartın carousel'in ortasından geçmesi sorununu iyileştir.
- [ ] Animasyon tamamlanmasını cooldown süresinden bağımsız, güvenilir biçimde yönet.
- [ ] Background opacity ve blur ayarlarını işlevsel hale getir (compositor kısıtlarını dikkate al).
- [ ] Overlay kenarlarında yumuşak blur geçişini araştır; global Hyprland görünümünü değiştirmemeli.

### Aşama 3 — Sistem entegrasyonu
- [ ] Global Hyprland keybind ve tek instance davranışı.
- [ ] awww daemon için güvenli başlangıç/bağımlılık kontrolü.
- [ ] Çoklu monitör desteği: monitör başına başlangıç wallpaper'ı, önizleme, onay ve geri yükleme.
- [ ] Backend provider seçimi ve ortak backend arayüzü.
- [ ] Kullanıcı config dosyasını uygun XDG config konumundan yükleme.

### Aşama 4 — İlk açık kaynak sürüm
- [ ] Kurulum ve kaldırma scriptleri.
- [ ] README: bağımlılıklar, kaynak koddan çalıştırma, kullanım ve config eklendi. Kurulum akışı ve ekran görüntüleri bekliyor.
- [ ] LICENSE içeriğini doğrula (MIT önerildi, nihai seçim doğrulanmadı).
- [ ] Temiz sistemde kurulum ve temel kullanım testleri.
- [ ] GitHub reposunu yayımla, sürüm etiketi ve changelog oluştur.

## 8. Geliştirme ve test

Proje kök dizininden çalıştır:

```bash
qs -p .
```

Mevcut wallpaper'ı sorgula:

```bash
awww query
```

Temel regresyon testleri:

- [x] Beş wallpaper ile tarama ve carousel görünümü.
- [x] Başlangıç wallpaper'ının doğru kaydedilmesi ve otomatik seçilmesi.
- [x] Scroll, klavye ve tıklama ile canlı önizleme.
- [x] Enter ile onaylama, Escape ile geri yükleme.
- [x] `live_preview = false` ile yalnızca onayda değiştirme.
- [x] `loop = true` ve `loop = false` davranışları.
- [x] Ekransız Quickshell ve sahte awww ile başarısız onay, kapalı daemon, görselsiz sorgu, sorgu zaman aşımı, eksik çalıştırılabilir dosya ve son isteğin öncelikli uygulanması.
- [x] Geciktirilmiş tarama sırasında config değişikliği, seçimin yeni listeye uyarlanması ve boş veya bulunamayan dizin.
- [x] Ekransız ortamda 100 giriş ve `visible_count = 4` ile 4 görünür kart, 6 yüklü kart.
- [x] Config ayrıştırma ve geçersiz değerler için varsayılanlar (Node.js).
- [ ] Çoklu monitör ve büyük koleksiyon testleri.

## 9. Bilinen sınırlamalar ve ortam notları

- Mevcut wallpaper sorgusu yalnızca ilk eşleşen monitörün görsel yolunu kaydediyor. Çoklu monitörde doğru geri yükleme garanti edilmiyor.
- Başlangıç görseli bilinmiyorsa canlı önizleme devre dışı kalır. Seçim Enter ile uygulanabilir ve Escape değişiklik yapmadan çıkar.
- Backend kuyruğu tüm ara istekleri değil, yalnızca en son bekleyen isteği saklıyor. Bu canlı önizleme için bilinçli bir tasarım tercihidir.
- Noctalia wallpaper modülü geliştirme ortamında devre dışı bırakıldı; diğer Noctalia bileşenleri kullanılmaya devam ediyor.
- awww daemon geliştirme sırasında elle başlatıldı; otomatik başlangıç henüz yapılandırılmadı.
- Hyprland blur kuralı yerel config'e eklendi; otomatik kurulum henüz yok.
- noctalia-qs, Qt 6.11.2 ile derlenmişken sistem Qt 6.12.1'e güncellendi. Yeniden derleme gerektiren uyumsuzluk uyarısı çözülmedi.
- Kaynak kodun tamamı 2 Aralık 2026 tarihinde incelendi. Hyprland overlay ve blur davranışı önceki yerel testlere dayanıyor. Bu turdaki testler ekransız yürütüldü. LICENSE dosyası boş, lisans seçimi bekliyor.

## 10. MVP hedefi

İlk yayımlanabilir sürümün amacı, Hyprland üzerinde tek monitörle güvenilir biçimde çalışan, kolay kurulan, config üzerinden özelleştirilebilen bir wallpaper seçicisi sunmaktır. Çoklu monitör ve ek backend'lerin ilk sürüme dahil edilmesi zorunlu değildir; bu önceliklendirme öneridir.

**Sıradaki adım:** Qt ile eşleşen noctalia-qs derlemesiyle Hyprland oturumunda çalışma zamanı regresyonlarını doğrulamak. Performans çalışması ekransız testlerle ilerleyebilir.
