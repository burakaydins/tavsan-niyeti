/**
 * Tavşan Niyeti - Vercel Serverless Function
 * Gemini üzerinden 4 satırlık Türkçe niyet/mani üretir.
 *
 * Ortam değişkenleri:
 *   GEMINI_API_KEY  (zorunlu)  Gemini API anahtarı. Yalnızca sunucuda durur, uygulamaya girmez.
 *   GEMINI_MODEL    (isteğe bağlı)  Model adı. Model değişirse uygulama güncellemesi gerekmez.
 *   GEMINI_FALLBACK_MODEL (isteğe bağlı) İlk deneme başarısız olursa (503, 429, zaman aşımı) denenecek model.
 *                   Tanımlı değilse aynı model bir kez daha denenir.
 *   RATE_LIMIT_PER_DAY (isteğe bağlı)  Bir IP adresinin günlük istek sınırı (varsayılan 30).
 *   UPSTASH_REDIS_REST_URL + UPSTASH_REDIS_REST_TOKEN  (isteğe bağlı, KV_REST_API_URL + KV_REST_API_TOKEN da olur)
 *       Tanımlıysa istek sınırı Redis'te kalıcı tutulur. Tanımlı değilse bellekteki kaba sınır kullanılır.
 *       Satılan paketlerin kullanım sayacı da burada tutulur; paket satışı açıksa Redis gereklidir.
 *   APPLE_BUNDLE_ID, APPLE_APP_ID, ALLOW_XCODE_PURCHASES  Paket doğrulaması için, bkz. api/_purchase.js
 *
 * İstek gövdesi: { category, purchase? }
 *   purchase: Günlük ücretsiz hak bitince uygulamanın gönderdiği, Apple imzalı satın alma kaydı (JWS).
 *   Varsa IP sınırı yerine paket hakkı kullanılır; paket bittiyse 402 döner.
 */
import { reservePackCredit } from "./_purchase.js";

const DEFAULT_MODEL = "gemini-3.5-flash-lite";
const MAX_LINE_LENGTH = 80;
// Uygulama 9 sn bekler; iki deneme bu süreye sığmalı.
const TOTAL_BUDGET_MS = 8200;
const FIRST_ATTEMPT_MS = 4500;
const MIN_RETRY_MS = 2500;
const RETRYABLE_STATUS = new Set([429, 500, 502, 503, 504]);
const DAY_MS = 24 * 60 * 60 * 1000;

// Uygulamadaki NiyetCategory.promptTheme ile aynı tutulmalı.
const categoryPrompts = {
  ask: "Aşk, sevda, gönül işleri ve kavuşma üzerine",
  cilve: "Naz, cilve, şakacı kur yapma ve tatlı atışma üzerine",
  hayat: "Hayat, sabır, umut ve insanın yolculuğu üzerine",
  is: "İş, emek, çalışma, helal rızık ve başarı üzerine",
  para: "Para, bereket, kazanç, tutumluluk ve kısmet üzerine",
  flort: "Flört, ilk tanışma, göz göze gelme ve heyecan üzerine",
  tutku: "Tutku, yakıcı sevda, özlem ve deli gönül üzerine",
  ayrilik: "Ayrılık, hasret, gurbet ve geride kalan hatıralar üzerine",
  dostluk: "Dostluk, vefa, arkadaşlık ve dayanışma üzerine",
  ihanet: "Vefasızlık, kırılan güven ve gönül kırgınlığı üzerine",
  dedikodu: "Mahalle dedikodusu, laf taşıma ve meraklı komşular üzerine, şakacı bir dille",
  itiraf: "Söylenemeyen sözler, gizli sevgi ve gönülden itiraf üzerine",
  mizah: "Gündelik hayatın komik halleri ve tatlı sakarlıklar üzerine, güldüren bir dille",
  gece: "Gece, ay, yıldızlar, uykusuzluk ve sessizlik üzerine",
  motivasyon: "Azim, cesaret, vazgeçmemek ve yeni başlangıçlar üzerine"
};
const ALLOWED_CATEGORIES = Object.keys(categoryPrompts);
const DEFAULT_CATEGORY = "hayat";

/**
 * Basit, bellekte tutulan istek sınırı.
 * DİKKAT: Sunucusuz ortamda her örnek kendi belleğini tutar ve soğuk başlangıçta sıfırlanır.
 * Bu yüzden yalnızca kaba kötüye kullanımı yavaşlatır. Kalıcı ve kesin bir sınır için
 * Vercel KV / Upstash Redis gibi bir depo kullanılmalıdır.
 */
const hits = new Map();

function isRateLimited(ip, limit) {
  const now = Date.now();
  const entry = hits.get(ip);
  if (!entry || now - entry.start > DAY_MS) {
    hits.set(ip, { start: now, count: 1 });
    if (hits.size > 5000) {
      for (const [key, value] of hits) {
        if (now - value.start > DAY_MS) hits.delete(key);
      }
    }
    return false;
  }
  entry.count += 1;
  return entry.count > limit;
}

/**
 * Kalıcı istek sınırı (Upstash Redis REST). Depo tanımlı değilse veya erişilemezse null döner;
 * çağıran taraf bellekteki sınıra düşer.
 */
async function isRateLimitedPersistent(ip, limit) {
  const url = process.env.UPSTASH_REDIS_REST_URL || process.env.KV_REST_API_URL;
  const token = process.env.UPSTASH_REDIS_REST_TOKEN || process.env.KV_REST_API_TOKEN;
  if (!url || !token) return null;

  const day = new Date().toISOString().slice(0, 10);
  const key = `tavsanniyeti:rl:${day}:${ip}`;

  try {
    const response = await fetch(`${url.replace(/\/$/, "")}/pipeline`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json"
      },
      body: JSON.stringify([
        ["INCR", key],
        ["EXPIRE", key, 172800]
      ])
    });
    if (!response.ok) return null;
    const results = await response.json();
    const count = Number(results?.[0]?.result);
    if (!Number.isFinite(count)) return null;
    return count > limit;
  } catch (storeError) {
    return null;
  }
}

function clientIp(req) {
  const forwarded = req.headers["x-forwarded-for"];
  if (typeof forwarded === "string" && forwarded.length > 0) {
    return forwarded.split(",")[0].trim();
  }
  return (req.socket && req.socket.remoteAddress) || "unknown";
}

export default async function handler(req, res) {
  res.setHeader("Cache-Control", "no-store");

  if (req.method !== "POST") {
    res.setHeader("Allow", "POST");
    return res.status(405).json({ error: "Yalnızca POST istekleri desteklenmektedir." });
  }

  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) {
    return res.status(500).json({ error: "Sunucu yapılandırması eksik." });
  }

  const body = req.body && typeof req.body === "object" ? req.body : {};

  // Satın alınmış paketle gelen istek: IP sınırı yerine paketin hakkı kullanılır
  let credit = null;
  if (body.purchase !== undefined) {
    credit = await reservePackCredit(body.purchase);
    if (!credit.ok) {
      return res.status(credit.status).json({ error: credit.error });
    }
  } else {
    const limit = Number.parseInt(process.env.RATE_LIMIT_PER_DAY || "30", 10) || 30;
    const ip = clientIp(req);
    const persistent = await isRateLimitedPersistent(ip, limit);
    const limited = persistent === null ? isRateLimited(ip, limit) : persistent;
    if (limited) {
      return res.status(429).json({ error: "Günlük istek sınırına ulaşıldı." });
    }
  }

  // Mani üretilemezse paketten ayrılan hak geri verilir
  let delivered = false;
  const category = ALLOWED_CATEGORIES.includes(body.category) ? body.category : DEFAULT_CATEGORY;
  const selectedTheme = categoryPrompts[category];
  const model = process.env.GEMINI_MODEL || DEFAULT_MODEL;

  const systemInstruction = `Sen geleneksel bir sokak tavşan niyetçisisin.
Görevin, niyet çeken kişiye moral veren, geleneksel halk manisi tarzında ve ölçüsünde tam 4 satırlık (dörtlük) bir Türkçe mani yazmaktır.
Tema: ${selectedTheme}.

Kurallar:
1. Kesinlikle tam 4 satır olmalıdır.
2. Geleneksel mani kafiye örgüsüne (a-a-b-a veya a-b-a-b) ve 7'li/8'li hece ölçüsüne yakın olmalıdır.
3. Asla selamlama, açıklama, başlık veya tırnak işareti koyma.
4. JSON formatında 'lines' anahtarı altında 4 elemanlı dizi olarak döndür:
   {"lines": ["1. satır", "2. satır", "3. satır", "4. satır"]}`;

  const requestBody = JSON.stringify({
    contents: [{ parts: [{ text: "Bana 4 satırlık bir niyet manisi üret." }] }],
    systemInstruction: { parts: [{ text: systemInstruction }] },
    generationConfig: { temperature: 0.8, responseMimeType: "application/json" }
  });

  /// Tek bir Gemini isteği. Yeniden denenebilir hatalarda { retry: true } döner.
  async function attempt(modelName, timeoutMs) {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), timeoutMs);
    try {
      const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(modelName)}:generateContent`;
      const response = await fetch(url, {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": apiKey },
        signal: controller.signal,
        body: requestBody
      });
      if (!response.ok) {
        console.error("Gemini API hatası:", response.status, modelName);
        return { retry: RETRYABLE_STATUS.has(response.status) };
      }
      const data = await response.json();
      const rawContent = data.candidates?.[0]?.content?.parts?.[0]?.text;
      if (!rawContent) return { retry: true };
      try {
        return { lines: JSON.parse(rawContent).lines };
      } catch {
        return { retry: true };
      }
    } catch (error) {
      console.error("Gemini isteği kesildi:", error && error.name ? error.name : "bilinmiyor", modelName);
      return { retry: true };
    } finally {
      clearTimeout(timer);
    }
  }

  try {
    const startedAt = Date.now();
    let result = await attempt(model, FIRST_ATTEMPT_MS);
    const remaining = TOTAL_BUDGET_MS - (Date.now() - startedAt);
    if (!result.lines && result.retry && remaining >= MIN_RETRY_MS) {
      const fallback = process.env.GEMINI_FALLBACK_MODEL || model;
      result = await attempt(fallback, remaining);
    }
    if (!result.lines) {
      return res.status(502).json({ error: "Mani servisinden yanıt alınamadı." });
    }
    const lines = result.lines;

    const valid =
      Array.isArray(lines) &&
      lines.length === 4 &&
      lines.every(
        (l) => typeof l === "string" && l.trim().length > 0 && l.trim().length <= MAX_LINE_LENGTH
      );

    if (!valid) {
      return res.status(422).json({ error: "Üretilen mani 4 satır kuralına uymuyor." });
    }

    delivered = true;
    return res.status(200).json({
      lines: lines.map((l) => l.trim()),
      source: "ai",
      category
    });
  } catch (error) {
    console.error("İşlem hatası:", error && error.name ? error.name : "bilinmiyor");
    return res.status(500).json({ error: "Sunucu hatası oluştu." });
  } finally {
    if (credit && !delivered) {
      await credit.release();
    }
  }
}
