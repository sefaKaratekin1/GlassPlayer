# GlassPlayer - Cross-Platform (iOS & Android) Liquid Glass Music Player

iOS (iPhone/iPad) ve Android için geliştirilmiş; arka planda kesintisiz müzik çalabilen, akışkan **Liquid Glass** tasarımlı müzik çalar, sohbet ve YouTube/Spotify MP3 indirici uygulaması.

---

## 🚀 Bilgisayarda Kurulum Olmadan Otomatik IPA & APK İndirme (GitHub Actions)

Bilgisayarınızda ne Mac/Xcode ne de Android Studio/JDK kurulu olmasına gerek yoktur! Projeyi GitHub'a attığınızda GitHub Actions hem iOS (`.ipa`) hem Android (`.apk`) çıktısını **otomatik olarak derler**.

### 1. Dosyaları GitHub'a Yükleyin:
Masaüstünüzdeki `GlassPlayer` klasöründe terminali açıp şu komutları çalıştırın:
```bash
git init
git add .
git commit -m "GlassPlayer iOS and Android Multiplatform Release"
git branch -M main
git remote add origin https://github.com/KULLANICI_ADINIZ/GlassPlayer.git
git push -u origin main
```

### 2. Hazır Dosyaları İndirin:
* GitHub reponuzda **Actions** sekmesine tıklayın.
* İki ayrı derleme otomatik başlayacaktır:
  1. **Build Android APK** -> 1-2 dakika içinde biter ve **Artifacts** kısmından doğrudan `GlassPlayer-Android-APK` (içinde `GlassPlayer.apk`) dosyanızı verir. Telefonunuza atıp tek tıkla kurabilirsiniz!
  2. **Build iOS IPA** -> macOS sunucusunda derlenir ve **Artifacts** kısmından `GlassPlayer.ipa` dosyanızı verir. Sideloadly ile yükleyebilirsiniz!

---

## 🌟 Öne Çıkan Özellikler

1. **İnternetsiz Müzik Dinleme & Klasör Seçimi:**
   * Telefonunuzdaki MP3 klasörünü seçip internet olmadan arka planda ve kilit ekranında dinleyebilirsiniz.
2. **Gelişmiş Çalma Modları:**
   * Listeden Çal, Karıştır ve Çal (Shuffle), Sürekli Tekrarla (Repeat 1).
3. **YouTube & Spotify MP3 İndirici:**
   * YouTube veya Spotify playlist bağlantısı yapıştırarak yüksek kaliteli MP3 indirebilirsiniz.
4. **Sohbet, Grup Kurma & Topluluk:**
   * Arkadaşlarınızla sohbet grupları kurabilir, mesajlaşabilirsiniz.
5. **Gizli Yönetici Doğrulaması:**
   * Profil ekranının en altındaki sürüm bilgisine 5 kez dokunarak yönetici şifresiyle sanatçı ataması yapabilirsiniz.
   * Gizli Güvenlik Anahtarınız: `GP_ADMIN_MASTER_2026`
