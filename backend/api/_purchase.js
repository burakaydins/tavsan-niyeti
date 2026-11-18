/**
 * Özel mani paketlerinin (tüketilebilir uygulama içi satın alma) doğrulanması ve sayılması.
 * Alt çizgiyle başlayan dosyalar Vercel'de ayrı bir adres olarak yayınlanmaz; yalnızca niyet.js kullanır.
 *
 * Uygulama, günlük ücretsiz hakkı bitince isteğe Apple'ın imzaladığı işlem kaydını (JWS) ekler.
 * Burada imza Apple kök sertifikalarına göre doğrulanır, paketin kaç maniye hak verdiği bulunur
 * ve işlem kimliği başına kullanım Redis'te sayılır. Böylece bir paket kaydı sınırsız kullanılamaz.
 *
 * Ortam değişkenleri:
 *   APPLE_BUNDLE_ID         Uygulamanın paket kimliği (varsayılan com.burak.tavsanniyeti)
 *   APPLE_APP_ID            App Store Connect'teki sayısal Apple ID. Gerçek (Production) satın almaları
 *                           doğrulamak için zorunlu; tanımlı değilse yalnızca Sandbox satın almaları kabul edilir.
 *   ALLOW_XCODE_PURCHASES   "1" ise Xcode'un yerel test mağazasından gelen (Apple imzası olmayan) kayıtlar da
 *                           kabul edilir. YALNIZCA deneme sunucusunda aç; yayında asla açma.
 *   UPSTASH_REDIS_REST_URL + UPSTASH_REDIS_REST_TOKEN (ya da KV_REST_API_URL + KV_REST_API_TOKEN)
 *                           Paket kullanım sayacı için gerekli. Yoksa sayaç bellekte tutulur ve
 *                           soğuk başlangıçta sıfırlanır (yalnızca deneme için).
 */
import { SignedDataVerifier, Environment } from "@apple/app-store-server-library";

/** Ürün kimliği → pakette kaç özel mani var. Uygulamadaki ManiPack ile aynı tutulmalı. */
export const PACKS = {
  "com.burak.tavsanniyeti.mani10": 10,
  "com.burak.tavsanniyeti.mani30": 30
};

const BUNDLE_ID = process.env.APPLE_BUNDLE_ID || "com.burak.tavsanniyeti";
const COUNTER_TTL_SECONDS = 60 * 60 * 24 * 730; // iki yıl
const APPLE_ROOT_CERT_URLS = [
  "https://www.apple.com/certificateauthority/AppleRootCA-G3.cer",
  "https://www.apple.com/certificateauthority/AppleRootCA-G2.cer",
  "https://www.apple.com/appleca/AppleIncRootCertificate.cer"
];

let rootCertsPromise = null;
const verifiers = new Map();
const memoryCounters = new Map();

/** Apple kök sertifikalarını bir kez indirir, sonraki isteklerde bellekten kullanır */
function loadRootCerts() {
  if (!rootCertsPromise) {
    rootCertsPromise = Promise.all(
      APPLE_ROOT_CERT_URLS.map(async (url) => {
        const response = await fetch(url);
        if (!response.ok) throw new Error(`Kök sertifika alınamadı: ${response.status}`);
        return Buffer.from(await response.arrayBuffer());
      })
    ).catch((error) => {
      rootCertsPromise = null; // bir sonraki istekte yeniden dene
      throw error;
    });
  }
  return rootCertsPromise;
}

/** JWS'in imzasız gövdesinden ortam bilgisini okur (doğrulama bundan sonra yapılır) */
function peekEnvironment(jws) {
  try {
    const payload = JSON.parse(Buffer.from(jws.split(".")[1], "base64url").toString("utf8"));
    return typeof payload.environment === "string" ? payload.environment : null;
  } catch {
    return null;
  }
}

async function verifierFor(environment) {
  if (verifiers.has(environment)) return verifiers.get(environment);
  const appAppleId = process.env.APPLE_APP_ID ? Number(process.env.APPLE_APP_ID) : undefined;
  const isLocal = environment === Environment.XCODE || environment === Environment.LOCAL_TESTING;
  const certs = isLocal ? [] : await loadRootCerts();
  const verifier = new SignedDataVerifier(certs, true, environment, BUNDLE_ID, appAppleId);
  verifiers.set(environment, verifier);
  return verifier;
}

function allowedEnvironment(raw) {
  switch (raw) {
    case Environment.PRODUCTION:
      return process.env.APPLE_APP_ID ? Environment.PRODUCTION : null;
    case Environment.SANDBOX:
      return Environment.SANDBOX;
    case Environment.XCODE:
    case Environment.LOCAL_TESTING:
      return process.env.ALLOW_XCODE_PURCHASES === "1" ? raw : null;
    default:
      return null;
  }
}

async function redis(commands) {
  const url = process.env.UPSTASH_REDIS_REST_URL || process.env.KV_REST_API_URL;
  const token = process.env.UPSTASH_REDIS_REST_TOKEN || process.env.KV_REST_API_TOKEN;
  if (!url || !token) return null;
  try {
    const response = await fetch(`${url.replace(/\/$/, "")}/pipeline`, {
      method: "POST",
      headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
      body: JSON.stringify(commands)
    });
    if (!response.ok) return null;
    return await response.json();
  } catch {
    return null;
  }
}

/** Sayaç bir artırılır; yeni değer döner */
async function incrementCounter(key) {
  const results = await redis([["INCR", key], ["EXPIRE", key, COUNTER_TTL_SECONDS]]);
  const count = Number(results?.[0]?.result);
  if (Number.isFinite(count)) return count;
  console.warn("Paket sayacı için Redis yok; bellekteki sayaç kullanılıyor.");
  const next = (memoryCounters.get(key) || 0) + 1;
  memoryCounters.set(key, next);
  return next;
}

async function decrementCounter(key) {
  const results = await redis([["DECR", key]]);
  if (results) return;
  const current = memoryCounters.get(key) || 0;
  memoryCounters.set(key, Math.max(0, current - 1));
}

/**
 * Paketten bir özel mani hakkı ayırır.
 * Başarılıysa { ok: true, release } döner; mani üretilemezse release() çağrılarak hak geri verilir.
 * Başarısızsa { ok: false, status, error } döner. 402: paketin hakları bitti.
 */
export async function reservePackCredit(jws) {
  if (typeof jws !== "string" || jws.split(".").length !== 3 || jws.length > 20000) {
    return { ok: false, status: 400, error: "Satın alma kaydı geçersiz." };
  }

  const environment = allowedEnvironment(peekEnvironment(jws));
  if (!environment) {
    return { ok: false, status: 403, error: "Satın alma kaydı bu sunucuda kabul edilmiyor." };
  }

  let transaction;
  try {
    const verifier = await verifierFor(environment);
    transaction = await verifier.verifyAndDecodeTransaction(jws);
  } catch (error) {
    console.error("Satın alma doğrulanamadı:", error && (error.status ?? error.message));
    return { ok: false, status: 403, error: "Satın alma doğrulanamadı." };
  }

  const perPack = PACKS[transaction.productId];
  if (!perPack || transaction.bundleId !== BUNDLE_ID) {
    return { ok: false, status: 403, error: "Bu ürün bu uygulamaya ait değil." };
  }
  if (transaction.revocationDate) {
    return { ok: false, status: 402, error: "Bu satın alma iade edilmiş." };
  }

  const total = perPack * Math.max(1, Number(transaction.quantity) || 1);
  const key = `tavsanniyeti:pack:${environment}:${transaction.transactionId}`;
  const used = await incrementCounter(key);
  if (used > total) {
    await decrementCounter(key);
    return { ok: false, status: 402, error: "Bu paketin hakları bitti." };
  }

  let released = false;
  return {
    ok: true,
    release: async () => {
      if (released) return;
      released = true;
      await decrementCounter(key);
    }
  };
}
