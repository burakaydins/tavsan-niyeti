import Foundation

@MainActor
public final class NiyetService: ObservableObject {
    public static let shared = NiyetService()
    
    private let modelName: String = "gemini-3.5-flash-lite"
    
    /// Secrets.plist dosyasından okunan API anahtarı
    public var apiKey: String? = nil
    
    private var localManiler: [Mani] = []
    
    public init() {
        loadApiKeyFromSecrets()
        loadLocalPool()
    }
    
    /// Secrets.plist dosyasından GEMINI_API_KEY anahtarını okur
    private func loadApiKeyFromSecrets() {
        guard let url = Bundle.main.url(forResource: "Secrets", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
              let key = plist["GEMINI_API_KEY"] as? String,
              !key.isEmpty,
              key != "BURAYA_GEMINI_API_KEY_GELECEK" else {
            print("ℹ️ Secrets.plist bulunamadı veya anahtar girilmemiş. Yalnızca yerel mani havuzu kullanılacak.")
            self.apiKey = nil
            return
        }
        
        self.apiKey = key
        print("✅ Gemini API anahtarı Secrets.plist dosyasından başarıyla yüklendi.")
    }
    
    /// Gömülü 500'lük maniler.json dosyasını yükler
    private func loadLocalPool() {
        guard let url = Bundle.main.url(forResource: "maniler", withExtension: "json") else {
            self.localManiler = [
                Mani(category: "genel", lines: [
                    "Gökten bir yıldız kaydı,",
                    "Gönlüm murada vardı.",
                    "Sabreyle aziz dostum,",
                    "Zor günler geride kaldı."
                ], source: "local")
            ]
            return
        }
        
        do {
            let data = try Data(contentsOf: url)
            let pool = try JSONDecoder().decode(ManiPoolResponse.self, from: data)
            self.localManiler = pool.maniler
            print("✅ Yerel mani havuzu yüklendi: \(self.localManiler.count) adet mani hazır.")
        } catch {
            print("Yerel mani havuzu yüklenemedi: \(error)")
        }
    }
    
    /// Niyet çeker:
    /// SRS v2 Kuralı: Tercih AI ise ve günlük kota varsa Gemini'yi çağırır.
    /// Hata durumunda 1 YENİDEN DENEME (Retry) yapar.
    /// Hala başarısızsa veya kota bitmişse anında 500'lük yerel havuzdan niyet çeker.
    public func fetchNiyet(category: NiyetCategory, preferAI: Bool = true) async -> Mani {
        if preferAI, let key = apiKey, !key.isEmpty, QuotaManager.shared.hasRemainingQuota {
            // 1. Deneme
            if let aiMani = await fetchFromGeminiDirect(category: category, key: key) {
                QuotaManager.shared.consumeAIQuota()
                return aiMani
            }
            
            // SRS v2 Madde 4 Kuralı: 1 YENİDEN DENEME (Retry)
            print("⚠️ 1. AI denemesi başarısız veya format uymadı. 1 kez yeniden deneniyor...")
            if let retryMani = await fetchFromGeminiDirect(category: category, key: key) {
                QuotaManager.shared.consumeAIQuota()
                return retryMani
            }
        }
        
        // Kotası bittiyse veya 2 deneme de başarısız olduysa kesintisiz yerel havuz
        return getRandomLocalMani(category: category)
    }
    
    /// Yerel havuzdan kategoriye göre rastgele mani seçer
    public func getRandomLocalMani(category: NiyetCategory) -> Mani {
        let filtered = localManiler.filter { $0.category == category.rawValue }
        if let random = (filtered.isEmpty ? localManiler : filtered).randomElement() {
            var item = random
            item.source = "local"
            return item
        }
        return Mani(
            category: category.rawValue,
            lines: ["Tavşan niyetin çekti,", "Kısmet kapına geldi.", "Gönlünü ferah eyle,", "Güzellik seni buldu."],
            source: "local"
        )
    }
    
    /// Doğrudan Gemini API'ye bağlanır (Tam 4 satırlık Türkçe mani kuralı)
    private func fetchFromGeminiDirect(category: NiyetCategory, key: String) async -> Mani? {
        let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/\(modelName):generateContent?key=\(key)"
        guard let url = URL(string: endpoint) else { return nil }
        
        let categoryPrompts: [String: String] = [
            "ask": "Aşk, sevda, gönül işleri, hasret ve kavuşma üzerine",
            "kariyer": "İş, azim, başarı, helal rızık ve gelecek hedefleri üzerine",
            "sans": "Kısmet, talih kuşu, bereket ve şans üzerine",
            "genel": "Hayat, sabır, umut, metanet ve sevinç üzerine"
        ]
        
        let theme = categoryPrompts[category.rawValue] ?? categoryPrompts["genel"]!
        
        // SRS v2 Madde 6: İsim / kişisel veri kesinlikle gönderilmez
        let systemPrompt = """
        Sen geleneksel bir Osmanlı / Türk sokak tavşan niyetçisisin.
        Görevin, niyet çeken kişiye moral veren, geleneksel halk manisi tarzında TAM 4 SATIRLIK (dörtlük) Türkçe bir mani yazmaktır.
        Tema: \(theme).
        
        Kurallar:
        1. Kesinlikle tam 4 satır olmalıdır.
        2. Klasik a-a-b-a veya a-b-a-b hece/kafiye ölçüsüne yakın olmalıdır.
        3. Asla selamlama, başlık, açıklama veya ek yazı yazma.
        4. SADECE JSON formatında şu şemayla döndür:
        {"lines": ["1. satır", "2. satır", "3. satır", "4. satır"]}
        """
        
        let requestBody: [String: Any] = [
            "contents": [
                ["parts": [["text": "Bana 4 satırlık bir niyet manisi üret."]]]
            ],
            "systemInstruction": [
                "parts": [["text": systemPrompt]]
            ],
            "generationConfig": [
                "temperature": 0.85,
                "responseMimeType": "application/json"
            ]
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 7.0 // SRS v2 Madde 3: 6-8 saniye kuralı
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                return nil
            }
            
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let candidates = json["candidates"] as? [[String: Any]],
                  let firstCandidate = candidates.first,
                  let content = firstCandidate["content"] as? [String: Any],
                  let parts = content["parts"] as? [[String: Any]],
                  let firstPart = parts.first,
                  let rawText = firstPart["text"] as? String else {
                return nil
            }
            
            guard let innerData = rawText.data(using: .utf8),
                  let parsed = try JSONSerialization.jsonObject(with: innerData) as? [String: Any],
                  let rawLines = parsed["lines"] as? [String] else {
                return nil
            }
            
            let lines = rawLines.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            
            // SRS v2 Madde 4: Tam 4 satır ve dolu olma kontrolü
            guard lines.count == 4, lines.allSatisfy({ !$0.isEmpty }) else {
                return nil
            }
            
            return Mani(category: category.rawValue, lines: lines, source: "ai")
        } catch {
            print("Gemini bağlantı hatası: \(error.localizedDescription)")
            return nil
        }
    }
}
