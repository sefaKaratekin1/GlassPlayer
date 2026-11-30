# GlassPlayer - iOS 16 Liquid Glass MP3 Çalar, Topluluk & İndirici

iOS 16+ için özel olarak geliştirilmiş; **Sideloadly**, **TrollStore** ve **AltStore** ile tam uyumlu, ücretsiz Apple ID ile sorunsuz imzalanabilen, arka planda kesintisiz müzik çalabilen, akışkan **Liquid Glass** tasarımlı müzik çalar, sohbet ve YouTube/Spotify indirici uygulaması.

---

## 🛠️ "import Citadel" iOS 17 Sorununun Çözümü & Analizi

Web araştırması ve resmi `orlandos-nl/Citadel` deposunun `Package.swift` geçmişi incelendiğinde:
- **Sorunun Nedeni:** Citadel (Swift SSH/SFTP kütüphanesi) `v0.7.0` sürümünden itibaren `Package.swift` içinde platform gereksinimini `.iOS(.v17)` olarak güncellemiştir (Swift 5.9'daki yeni Concurrency API ve SwiftNIO AsyncChannel zorunluluğundan dolayı). Bu yüzden iOS 16 projelerinde derleme hatası verir.
- **Çözüm:** 
  1. iOS 16 desteğini koruyan son kararlı sürüm **`0.5.0`** (veya `0.5.x`) sürümüdür (`.iOS(.v14)` ve `.iOS(.v16)` tam uyumludur).
  2. Eğer SPM ile ekleyecekseniz kuralı `exact: "0.5.0"` olarak belirlemeniz gerekir.
  3. Müzik çalar uygulamanızda bağımlılık kaynaklı iOS 17 çakışmalarını önlemek için projeye gereksiz harici kütüphane dayatması yapılmamış, tüm ağ ve indirme işlemleri iOS 16'nın yerel `URLSession` ve `AVFoundation` API'ları ile optimize edilmiştir.

---

##  Yeni Eklenen Özellikler

### 1.  Kullanıcı Hesapları, Misafir Modu & Takipleşme
- **Misafir (Guest) Modu:** Hesap açmak zorunda kalmadan tüm internetsiz müzik çalma ve indirme özelliklerini tam fonksiyonlu kullanabilirsiniz.
- **Kullanıcı Kayıt & Giriş:** Basit kullanıcı adı ve profil biyografisi ile hızlı hesap açma.
- **Takipleşme Sistemi:** Arkadaşlarınızı veya sanatçıları takip edebilir, takipçi/takip edilen sayılarını görebilirsiniz.

### 2.  Admin Yetkisiyle "Şarkıcı / Sanatçı" Yapma
- **Admin Rolü:** Sistem yöneticisi hesabıyla (örn. `admin` kullanıcı adı) Admin Paneline erişebilirsiniz.
- **Şarkıcı Yetkisi:** Admin, normal dinleyici hesaplarını tek tıkla **"Şarkıcı / Sanatçı"** rütbesine yükseltebilir.
- **Şarkı Yükleme:** Şarkıcı olan kullanıcıların profilinde mavi rozet görünür ve şarkı ekleme/yayınlama yetkisi aktifleşir.

### 3.  Mesajlaşma, Grup Sohbetleri, Fotoğraf & GIPHY GIF
- **Grup Sohbetleri:** Arkadaşlarınızla müzik kulübü veya ortak sohbet grupları kurabilirsiniz.
- **Birebir (DM) Mesajlaşma:** Takip ettiğiniz kişilerle özel sohbet edebilirsiniz.
- **Fotoğraf Gönderme:** Sohbet içinde fotoğraf arşivinizden görsel seçip gönderebilirsiniz.
- **GIPHY Entegrasyonu:** Entegre GIPHY arama motoru ile trend olan veya aradığınız animasyonlu GIF'leri anında sohbete atabilirsiniz.

### 4.  Spotify Çalma Listesi Linkinden Direkt MP3 İndirme
- Spotify Çalma Listesi linkini (örn: `https://open.spotify.com/playlist/...`) yapıştırın.
- Uygulama listedeki tüm parçaları ve sanatçıları otomatik ayrıştırır.
- **"Tüm Çalma Listesini İndir"** butonuna bastığınızda şarkılar sırayla yüksek kalitede MP3 olarak indirilir, otomatik yeni bir çalma listesi oluşturulur ve internetsiz dinlemeye hazır hale gelir.

### 5.  İnternetsiz Dinleme & Yerel Klasör Desteği
- Uygulamanın en temel kuralı olan internetsiz müzik dinleme özelliği tamamen korunmuştur.
- Telefonunuzdaki yerel MP3 klasörünü seçebilir, indirdiğiniz müzikleri hiçbir internet bağlantısı olmadan arka planda ve kilit ekranında dinleyebilirsiniz.

---

##  Sideloadly ile Yükleme Rehberi

1. GitHub deponuzdaki **Actions** sekmesinden derlenen `GlassPlayer.ipa` dosyasını indirin.
2. Bilgisayarınızda **Sideloadly**'yi açıp IPA dosyasını sürükleyin.
3. Apple ID'nizi girip **Start** butonuna basın.
4. iPhone'unuzda **Ayarlar -> Gizlilik ve Güvenlik -> Geliştirici Modu**'nu açıp telefonu yeniden başlatın.
5. **Ayarlar -> Genel -> VPN ve Aygıt Yönetimi** bölümünden Apple ID'nize "Güven" deyin.
