# 🐇 Tavşan Niyeti — iOS Uygulaması

Geleneksel Türk sokak niyetçiliği kültürünü modern, minimalist ve akıcı bir iOS deneyimine dönüştüren nostaljik bir mani yazma uygulaması.

<p align="center">
  <img src="ios/TavsanNiyeti/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="180" alt="Tavşan Niyeti Logo" style="border-radius: 36px; box-shadow: 0 8px 24px rgba(0,0,0,0.15);" />
</p>

<p align="center">
  <i>"Kısmetine inat etme, sabret!"</i>
</p>

---

## ✨ Özellikler

- **📜 1.500 Manilik Arşiv:** 15 kategoride (Aşk, Cilve, Hayat, İş, Para, Flört, Tutku, Ayrılık, Dostluk, İhanet, Dedikodu, İtiraf, Mizah, Gece, Motivasyon) 100'er adet, 4 dizeli ve 7 heceli, yapay zekâ ile yazılmış Türkçe mani. Kaynak metinler `content/maniler/` altında; `python3 content/kontrol.py --yaz` denetleyip uygulamanın `maniler.json` dosyasını üretir.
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
