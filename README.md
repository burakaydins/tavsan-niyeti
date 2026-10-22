# 🐇 Tavşan Niyeti — iOS Uygulaması

Geleneksel Türk sokak niyetçiliği kültürünü modern, minimalist ve akıcı bir iOS deneyimine dönüştüren nostaljik bir fal ve mani uygulaması.

<p align="center">
  <img src="ios/TavsanNiyeti/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="180" alt="Tavşan Niyeti Logo" style="border-radius: 36px; box-shadow: 0 8px 24px rgba(0,0,0,0.15);" />
</p>

<p align="center">
  <i>"Kısmetine inat etme, sabret!"</i>
</p>

---

## ✨ Özellikler

- **📜 500 Adetlik Geleneksel Mani Arşivi:** Anonim halk edebiyatından derlenmiş, 4 farklı temada (Aşk & Gönül, İş & Gelecek, Şans & Kısmet, Genel) tam 500 adet 4 satırlık geleneksel Türkçe mani.
- **⚡️ %100 Çevrimdışı (Offline-First):** İnternet bağlantısı gerektirmeden, metroda veya uçak modunda bile anında niyet çekme.
- **✨ Canlı Kişiselleştirilmiş Niyetler:** Günlük özel niyet modu ile temaya uygun taptaze maniler.
- **🎨 Nostaljik Tasarım & Animasyon:** Parşömen dokusu, 3D çevrilen niyet kartı, Osmanlı tarzı kırmızı kabartmalı balmumu mühür damgası ve haptik titreşim geri bildirimi.
- **📖 Niyet Defterim (Favoriler & Geçmiş):** Beğenilen niyetleri favorilere ekleme (❤️) ve çekilen son 50 niyetin kronolojik geçmişi.
- **📸 Yüksek Çözünürlüklü Kart İhracı:** Apple `ImageRenderer` motoruyla niyet kartını doğrudan resim (PNG) formatında Instagram Hikayeleri veya mesajlaşma uygulamalarında paylaşabilme.

---

## 🛠 Teknoloji Yığını

- **Dil & Çatı:** Swift 5 / SwiftUI (iOS 16+)
- **Mimari:** MVVM (Model-View-ViewModel) + Observer Pattern
- **Grafik & Paylaşım:** `ImageRenderer`, `CoreImage` (Dinamik QR Kod üretimi), `ShareLink`
- **Veri Saklama:** `UserDefaults` (Codable kalıcı yerel hafıza)
- **Haptik & Ses:** `UIImpactFeedbackGenerator`, `UINotificationFeedbackGenerator`, `AudioToolbox`
- **Harici Bağımlılık:** 0 (Tamamen yerel Apple framework'leri ile sıfır harici kütüphane)

---

## 🚀 Kurulum ve Çalıştırma

1. Depoyu klonlayın:
   ```bash
   git clone https://github.com/burakaydin/tavsan-niyeti.git
   cd tavsan-niyeti
   ```

2. Xcode ile projeyi açın:
   ```bash
   open ios/TavsanNiyeti.xcodeproj
   ```

3. Hedef simülatörü (veya bağlı iPhone'unuzu) seçip **Cmd + R** tuşlarına basarak çalıştırın.

---

## 📄 Lisans

Bu proje geleneksel halk kültürünü yaşatmak amacıyla geliştirilmiş kültürel ve açık kaynaklı bir deneyimdir. MIT Lisansı ile sunulmaktadır.
