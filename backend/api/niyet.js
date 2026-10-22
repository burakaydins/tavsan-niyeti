/**
 * Tavşan Niyeti - Vercel Serverless Function
 * Gemini 1.5 Flash üzerinden 4 satırlık Türkçe niyet/mani üretir.
 */

export default async function handler(req, res) {
  // CORS başlıkları (Geliştirme ve mobil istemci için)
  res.setHeader("Access-Control-Allow-Credentials", true);
  res.setHeader("Access-Control-Allow-Origin", "*");
  res.setHeader("Access-Control-Allow-Methods", "GET,OPTIONS,PATCH,DELETE,POST,PUT");
  res.setHeader(
    "Access-Control-Allow-Headers",
    "X-CSRF-Token, X-Requested-With, Accept, Accept-Version, Content-Length, Content-MD5, Content-Type, Date, X-Api-Version, X-Device-Id"
  );

  if (req.method === "OPTIONS") {
    return res.status(200).end();
  }

  if (req.method !== "POST") {
    return res.status(405).json({ error: "Yalnızca POST istekleri desteklenmektedir." });
  }

  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) {
    return res.status(500).json({ error: "GEMINI_API_KEY ortam değişkeni tanımlı değil." });
  }

  const { category = "genel" } = req.body || {};

  const categoryPrompts = {
    ask: "Aşk, sevda, gönül işleri ve kavuşma üzerine",
    kariyer: "İş, başarı, rızık, çalışma ve gelecek hedefleri üzerine",
    sans: "Kısmet, talih, umulmadık güzellikler ve şans üzerine",
    genel: "Hayat, sabır, umut ve sevinç üzerine"
  };

  const selectedTheme = categoryPrompts[category] || categoryPrompts.genel;

  const systemInstruction = `Sen geleneksel bir sokak tavşan niyetçisisin. 
Görevin, niyet çeken kişiye moral veren, geleneksel halk manisi tarzında ve ölçüsünde tam 4 satırlık (dörtlük) bir Türkçe mani yazmaktır.
Tema: ${selectedTheme}.

Kurallar:
1. Kesinlikle tam 4 satır olmalıdır.
2. Geleneksel mani kafiye örgüsüne (a-a-b-a veya a-b-a-b) ve 7'li/8'li hece ölçüsüne yakın olmalıdır.
3. Asla selamlama, açıklama, başlık veya tırnak işareti koyma.
4. JSON formatında 'lines' anahtarı altında 4 elemanlı dizi olarak döndür:
   {"lines": ["1. satır", "2. satır", "3. satır", "4. satır"]}`;

  try {
    const url = `https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=${apiKey}`;

    const geminiResponse = await fetch(url, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [
          {
            parts: [{ text: `Bana ${category} temalı 4 satırlık niyet manisi ver.` }]
          }
        ],
        systemInstruction: {
          parts: [{ text: systemInstruction }]
        },
        generationConfig: {
          temperature: 0.8,
          responseMimeType: "application/json"
        }
      })
    });

    if (!geminiResponse.ok) {
      const errText = await geminiResponse.text();
      console.error("Gemini API hatası:", errText);
      return res.status(502).json({ error: "Gemini servisinden yanıt alınamadı." });
    }

    const data = await geminiResponse.json();
    const rawContent = data.candidates?.[0]?.content?.parts?.[0]?.text;

    if (!rawContent) {
      return res.status(502).json({ error: "Boş yanıt üretildi." });
    }

    const parsed = JSON.parse(rawContent);
    const lines = parsed.lines;

    // SRS v2 Doğrulama Kuralı: Tam 4 satır ve dolu olmalı
    if (!Array.isArray(lines) || lines.length !== 4 || lines.some(l => !l || typeof l !== "string" || l.trim().length === 0)) {
      return res.status(422).json({ error: "Üretilen mani 4 satır kuralına uymuyor." });
    }

    return res.status(200).json({
      lines: lines.map(l => l.trim()),
      source: "ai",
      category
    });
  } catch (error) {
    console.error("İşlem hatası:", error);
    return res.status(500).json({ error: "Sunucu hatası oluştu." });
  }
}
