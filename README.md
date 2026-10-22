# Tavşan Niyeti — Yazılım Gereksinimleri (SRS) v2 (iOS & Vercel Sürümü)

**Tarih:** 22 Ekim 2026  
**Yazar:** @Burak  
**Platform:** iOS 16+ (SwiftUI) & Vercel Serverless Function  

---

## 1. Yönetici Özeti ve Vizyon

Bu sürümde uygulama, geleneksel Türk sokak kültürü olan "Tavşan Niyeti" çekme deneyimini modern, minimalist ve akıcı bir iOS uygulamasına dönüştürür.

- **Sıfır İşletme Maliyeti:** Yapay zeka katmanı Gemini'nin ücretsiz kotasıyla, proxy katmanı Vercel Serverless Functions ücretsiz (Hobby) planıyla çalışır.
- **Offline-First (İnternetsiz Kesintisiz Çalışma):** Çekirdek akış cihazda gömülü bulunan zengin mani havuzudur. İnternet bağlantısı olmasa veya API kotası dolsa dahi uygulama eksiksiz çalışır.
- **Gizli API & Güvenli Mimari:** Gemini API anahtarı istemci (iOS) tarafında bulunmaz; Vercel üzerindeki Environment Secrets ile korunur.
- **Teknoloji Bağımsızlığı ve Hafiflik:** Ağ işlemleri harici kütüphane olmadan doğrudan native `URLSession` ile yürütülür; kart paylaşımı için native `CoreImage` QR oluşturucu kullanılır.

---

## 2. Revizyon Karşılaştırma Tablosu

| Konu | İlk Android SRS | v2 (iOS & Vercel Uyarlaması) | Gerekçe / Avantaj |
| :--- | :--- | :--- | :--- |
| **Yapay Zeka** | OpenAI GPT-4o-mini (Cihazdan doğrudan) | **Gemini Free Tier (Vercel Proxy arkasında)** | Maliyetsiz katman; API anahtarı IPA paketinde açığa çıkmaz. |
| **Proxy / Backend** | Cloudflare Worker | **Vercel Serverless Function (`/api/niyet`)** | Sıfır maliyet, Node.js/TypeScript ekosistemi, GitHub entegrasyonu ve kolay yönetim. |
| **İstemci Çatısı** | Jetpack Compose / Ktor | **SwiftUI + Native `URLSession`** | iOS ekosistemine %100 yerel uyum, harici ağ bağımlılığı gerektirmez. |
| **Çekirdek Akış** | AI zorunlu, havuz yedek | **Gömülü Mani Havuzu ana akış, AI isteğe bağlı** | Çevrimdışı çalışabilirlik, anında niyet çekme (sıfır bekleme). |
| **AI Zaman Aşımı** | 3 saniye | **6–8 saniye (Animasyon ile maskelenmiş)** | Mobil ağlarda istek düşmelerini engeller; kullanıcı bu sürede tavşan animasyonunu izler. |
| **Çıktı Doğrulama** | Yok | **4 satır denetimi, uzunluk ve doluluk kontrolü** | Yapay zekanın mani ölçüsünü bozmasını engeller; geçersiz yanıtta yerel havuza düşer. |
| **Kota & Sınır** | Cihazda | **İstemcide `@AppStorage` + Vercel'de IP/Cihaz sınırı** | Cihaz saati değiştirilse bile Vercel üzerinde kötüye kullanım engellenir. |
| **Gizlilik & Mağaza** | Play Store Data Safety | **App Store Privacy Nutrition Labels** | Gemini'ye PII (ad, e-posta) gönderilmez, anonim niyet temaları üretilir. |
| **Kart Altı & Paylaşım**| Web domaini | **App Store Linki + Native QR Kod (`CoreImage`)** | Domain/hosting masrafı olmaz; kart kaydedildiğinde veya paylaşıldığında mağaza bağlantısı görünür. |

---

## 3. Sistem Mimarisi

```mermaid
flowchart TD
    subgraph Client [iOS Uygulaması - SwiftUI]
        UI[Kullanıcı Arayüzü: Tavşan & Niyet Kutusu]
        VM[NiyetViewModel]
        LocalPool[(Gömülü maniler.json)]
        Validator[4 Satır & Format Denetçisi]
        QRGen[CoreImage QR Kod Üretici]
        CardView[Niyet Kartı Görünümü]
        
        UI --> VM
        VM -->|1. Çevrimdışı / Hızlı Mod| LocalPool
        LocalPool --> CardView
    end

    subgraph Backend [Vercel Serverless]
        VercelAPI["/api/niyet (Node.js/TS)"]
        RateLimit[IP & Cihaz Limitleyici]
        PromptEngine[Sistem Promptu & 4 Satır Kuralı]
    end

    subgraph External [Dış Servis]
        Gemini[Google Gemini API - Free Tier]
    end

    VM -->|2. AI ile Niyet İsteği| VercelAPI
    VercelAPI --> RateLimit
    RateLimit --> PromptEngine
    PromptEngine --> Gemini
    Gemini --> PromptEngine
    PromptEngine --> VercelAPI
    VercelAPI -->|JSON Yanıtı| VM
    VM --> Validator
    Validator -->|Geçerliyse| CardView
    Validator -->|Hatalıysa / Timeout| LocalPool
    CardView --> QRGen
```

---

## 4. Vercel Backend Gereksinimleri (`/api/niyet`)

1. **Çalışma Ortamı:** Node.js 18+ veya 20+ (Edge veya Standart Serverless).
2. **Ortam Değişkeni (Secret):** `GEMINI_API_KEY` (Vercel paneli üzerinden tanımlanır).
3. **İstek Formatı (POST):**
   ```json
   {
     "category": "ask | kariyer | genel | para",
     "deviceId": "anonim-uuid"
   }
   ```
4. **Sistem Promptu:**
   > "Sen geleneksel bir tavşan niyetçisisin. Kullanıcının seçtiği kategoriye uygun, umut veren veya düşündüren, geleneksel ölçüde tam 4 satırlık (dörtlük) Türkçe bir mani yaz. Asla açıklama ekleme, sadece 4 satır mani döndür."
5. **Yanıt Formatı:**
   ```json
   {
     "lines": [
       "Gökten bir yıldız kaydı,",
       "Gönlüm murada vardı.",
       "Sabreyle aziz dostum,",
       "Zor günler geride kaldı."
     ],
     "source": "ai",
     "category": "genel"
   }
   ```

---

## 5. iOS İstemci Gereksinimleri

### 5.1. UI ve Animasyon Katmanı
- **Giriş / Ana Ekran:**
  - Niyet çeken sevimli tavşan illüstrasyonu / animasyonu.
  - "Niyet Çek" butonu (Dokunulduğunda haptik geri bildirim: `UIImpactFeedbackGenerator`).
  - Kategori seçici (Genel, Aşk, Gelecek/Kariyer, Şans).
- **Sonuç / Kart Ekranı:**
  - Eskitilmiş kağıt / nostaljik niyet kartı tasarımı.
  - 4 satırlı maninin daktilo veya el yazısı fontuyla dikey/yatay ortalanmış görünümü.
  - Kartın altında küçük dinamik App Store QR kodu ve "Tavşan Niyeti ile çekildi" ibaresi.
  - `ShareLink` ile kartı görsel olarak Instagram Hikayeleri, WhatsApp vb. kanallarda paylaşabilme.

### 5.2. Dayanıklılık ve Fallback (Geri Çekilme) Stratejisi
- Ağ isteği başlatıldığında **7 saniyelik zaman aşımı (timeout)** sayacı çalışır.
- Kullanıcıya bu sürede sevimli bir "Tavşan niyetinizi seçiyor..." animasyonu gösterilir.
- Eğer:
  - Cihaz internetsizse,
  - 7 saniye içinde yanıt gelmezse,
  - Vercel veya Gemini hata (5xx, 429 kota aşımı) dönerse,
  - Dönen yanıt tam 4 satır değilse;
  
  **Kullanıcıya hiçbir hata hissettirilmeden** anında yerel `maniler.json` dosyasından o kategoriye uygun rastgele bir mani çekilir ve kart üretilir.
