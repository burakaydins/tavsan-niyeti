# ASO önerisi: Tavşan Niyeti (Türkiye App Store)

Hazırlandığı tarih: 19 Kasım 2026. Uygulama incelemedeyken hazırlandı; ad, alt başlık ve anahtar kelimeler
ancak yeni bir sürümle (1.0.1) değiştirilebilir. Tanıtım metni (Promotional Text) her an değiştirilebilir.

Kural: "fal", "falı", "tarot", "kahve" gibi kelimeler hiçbir alanda kullanılmaz (App Store 4.3(b) riski).

## 1. Arama araştırması (iTunes Search API, Türkiye mağazası, 19 Kasım 2026)

| Arama | İlk sonuçlar | Yorum |
|---|---|---|
| mani | Mani Wallet, Minecraft, kumbara uygulamaları | **Hiç mani/şiir uygulaması yok.** En büyük fırsat. |
| maniler | Manila şehir uygulamaları | Boş. "maniler" anahtar kelimelerde olmalı. |
| tavşan niyeti | 0 sonuç | Marka araması boş; yayında ilk biz çıkarız. |
| niyet | Namaz, dua ve Kuran uygulamaları | Arayan kişi dini uygulama arıyor; hedeflemeye değmez. |
| kısmet | Tarot ve kahve falı uygulamaları (on binlerce oy) | Rekabet çok güçlü ve fal kategorisiyle karışıyor; düşük öncelik. |
| aşk sözleri | 5 oylu küçük uygulamalar | Rekabet zayıf, arama hacmi büyük ihtimalle yüksek. İyi fırsat. |
| günün sözü | 3–9 oylu küçük uygulamalar | Rekabet zayıf; Günün Manisi ve widget'la tam uyuşuyor. |
| güzel sözler, durum sözleri | 2–32 oylu küçük uygulamalar | Rekabet zayıf. |
| şiir | Şiir arşivleri (birkaç bin oya kadar) | Orta rekabet. |
| türkü | TRT Dinle, türkü sözü arşivleri | Komşu kitle; anahtar kelimede yer alabilir. |

Sonuç: "mani" ve "sözler" ailesi (aşk sözleri, günün sözü, güzel sözler) hem boş hem de uygulamayı doğru
anlatıyor. "Niyet" ve "kısmet" yanlış kitleyi (dini uygulamalar, fal) getiriyor.

## 2. Önerilen meta veriler

Apple ad, alt başlık ve anahtar kelime alanlarındaki kelimeleri birleştirerek arar. Bu yüzden bir kelime
bir alanda varsa diğerinde tekrarlanmaz.

| Alan | Şimdiki | Önerilen | Uzunluk |
|---|---|---|---|
| Ad (30) | Tavşan Niyeti | **Tavşan Niyeti: Mani & Sözler** | 28 |
| Alt başlık (30) | Halk manileri ve tavşan zarfı | **Aşk sözleri ve günün manisi** | 27 |
| Anahtar kelimeler (100) | mani,maniler,halk edebiyatı,tavşan,niyet,… | **maniler,şiir,söz,durum,güzel,anlamlı,romantik,sevgili,dörtlük,kısmet,türkü,halk,gelenek,şair** | 92 |

Neden:
- Ad, en güçlü alan: "mani" ve "sözler" adda olunca "mani", "sözler", "tavşan" aramalarında üst sıraya çıkma şansı artar.
- Alt başlık "aşk sözleri" ve "günün manisi / günün sözü" aramalarını yakalar.
- Anahtar kelimelerde addaki ve alt başlıktaki kelimeler (tavşan, niyeti, mani, sözler, aşk, sözleri, günün, manisi) tekrarlanmadı.
  Boşluk yok; tekil kelimeler seçildi, Apple bunları kendi içinde birleştirir ("güzel" + "söz" → "güzel sözler", "durum" + "söz" → "durum sözleri").
- "kısmet" bilinçli olarak tek ve düşük öncelikli bir kelime olarak tutuldu; istenirse "eğlence" ile değiştirilebilir.

## 3. Tanıtım metni (170, her an değiştirilebilir)

> Tavşan sandığa uzanır, zarfı çeker, sana bir mani çıkar. 1.500 halk manisi, her gün yeni bir Günün Manisi ve sana özel yazılan maniler.

(135 karakter) Özel günlerde değiştirilebilir: Sevgililer Günü'nde "Sevgiline bir mani gönder", yılbaşında "Yeni yılın ilk manisi".

## 4. Açıklamanın ilk üç satırı ("daha fazla"ya basmadan görünen kısım)

> Eski sokakların neşeli geleneği cebinde: tavşan sandıktan bir zarf çeker, zarftan sana bir mani çıkar.
> Aşk, hayat, dostluk, mizah… 15 kategoride 1.500 halk manisi; internetsiz ve sınırsız.
> Her gün yeni bir Günün Manisi ana ekranında: widget'ı ekle, sevdiğine gönder.

Açıklamanın geri kalanı `content/appstore.md` ile aynı kalabilir; şu bölüm eklenmeli:

> GÜNÜN MANİSİ
> Maniler sekmesinde her gün yeni bir mani seni bekler. Ana ekrana Günün Manisi widget'ını ekle, güne bir maniyle başla.

Not: Apple açıklamayı arama için dizinlemez; açıklama dönüşüm içindir, anahtar kelime doldurmaya gerek yok.

## 5. Ekran görüntüleri (6,9 inç, ilk 3 tanesi en önemlisi)

Her ekran görüntüsünün üstüne kısa, büyük bir başlık:

1. **"Tavşan senin için zarf çeksin"**: tavşanın zarf çektiği an (video karesi) ve Niyet Çek düğmesi.
2. **"1.500 halk manisi, internetsiz"**: açılmış geleneksel mani kartı.
3. **"Sana özel, yepyeni maniler"**: Özel Kısmet kartı.
4. **"Her gün yeni bir Günün Manisi"**: Maniler sekmesindeki kart ve ana ekrandaki widget.
5. **"15 kategori: aşktan mizaha"**: Maniler ızgarası.
6. **"Sevdiğin manileri sakla ve paylaş"**: Favoriler ve paylaşım kartı.

İsteğe bağlı: 15–25 saniyelik önizleme videosu (uygulama açılışı → zarf çekme → kart açılması). Arama sonucunda
otomatik oynadığı için dönüşüme en çok etki eden öğe.

## 6. Puan ve yorumlar

- Puanlama isteği 5., 25. ve 75. manide (uygulamada hazır).
- İlk haftalarda tanıdıklardan gerçek yorum istemek serbest; teşvikli (ödüllü) yorum istemek Apple kurallarına aykırı.
- Gelen yorumlara App Store Connect'ten cevap vermek dönüşümü artırır.

## 7. Takip

- App Store Connect > Analytics: "App Store Search" kaynaklı gösterim ve indirmeler.
- 4–6 hafta sonra anahtar kelimeleri gözden geçir: indirme getirmeyen kelimeleri değiştir.
- Özel ürün sayfaları (Custom Product Pages): Sevgililer Günü gibi dönemlerde "aşk sözleri" odaklı ayrı bir sayfa.

## 8. Uygulama sırası

1. **1.0 yayına çıkınca:** Tanıtım metni (3. bölüm); yayındaki sürümde yeni sürüm gerekmeden değişir.
2. **1.0.1 ile:** Ad, alt başlık, anahtar kelimeler, açıklama, yeni ekran görüntüleri.
3. **4–6 hafta sonra:** Analytics'e göre anahtar kelime düzeltmesi.
