import Foundation

@MainActor
public final class NiyetService: ObservableObject {
    public static let shared = NiyetService()
    
    /// Özel mani üreten sunucu adresi (Info.plist > NiyetAPIURL). Yayın sürümünde tek yapay zekâ yolu budur.
    private let backendURL: URL? = AppConfig.niyetAPIURL
    
    #if DEBUG
    /// Yalnızca geliştirme derlemesinde: Secrets.plist içindeki anahtarla doğrudan Gemini'ye bağlanmak için.
    /// Secrets.plist yayın (Release) derlemesinde pakete girmez.
    private let debugModelName: String = "gemini-3.5-flash-lite"
    private var debugApiKey: String? = nil
    #endif
    
    private var localManiler: [Mani] = []
    
    public init() {
        #if DEBUG
        loadDebugApiKeyFromSecrets()
        #endif
        loadLocalPool()
    }
    
    /// Bütün yerel maniler (atölyedeki kafiye önerileri ve Günün Oyunu için)
    var havuz: [Mani] { localManiler }

    /// Yerel havuzdaki toplam mani sayısı
    public var localCount: Int { localManiler.count }

    /// Bugünün manisi (widget'la aynı seçim; bkz. GununManisi)
    public var maniOfTheDay: Mani? {
        guard var mani = GununManisi.mani(in: localManiler) else { return nil }
        mani.source = "local"
        return mani
    }

    /// Bir kategorideki bütün yerel maniler (kütüphane için, dosyadaki sırayla)
    public func localManiler(for category: NiyetCategory) -> [Mani] {
        localManiler.filter { $0.category == category.rawValue }.map { mani in
            var item = mani
            item.source = "local"
            return item
        }
    }

    /// Yerel manilerde arama: büyük-küçük harf ve şapka/nokta farkı gözetmeden, Türkçe kurallarıyla.
    /// Her kelime manide geçmeli (ör. "gül bahçe").
    public func searchLocal(_ query: String, limit: Int = 60) -> [Mani] {
        let words = Self.fold(query).split(separator: " ").map(String.init).filter { !$0.isEmpty }
        guard !words.isEmpty else { return [] }
        var results: [Mani] = []
        for mani in localManiler {
            let text = Self.fold(mani.lines.joined(separator: " "))
            if words.allSatisfy({ text.contains($0) }) {
                var item = mani
                item.source = "local"
                results.append(item)
                if results.count >= limit { break }
            }
        }
        return results
    }

    /// Arama için metni sadeleştirir: "Gönül" → "gonul", "IŞIK" → "isik"
    private static func fold(_ text: String) -> String {
        text.lowercased(with: Locale(identifier: "tr_TR"))
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "tr_TR"))
            .replacingOccurrences(of: "ı", with: "i")
            .components(separatedBy: CharacterSet.letters.union(.whitespaces).inverted)
            .joined()
    }

    /// Bir kategorideki yerel mani sayısı
    public func localCount(for category: NiyetCategory) -> Int {
        localManiler.reduce(0) { $0 + ($1.category == category.rawValue ? 1 : 0) }
    }

    /// Özel (yapay zekâ) mani üretilebiliyor mu?
    public var isAIAvailable: Bool {
        if backendURL != nil { return true }
        #if DEBUG
        return debugApiKey != nil
        #else
        return false
        #endif
    }
    
    private func debugLog(_ message: @autoclosure () -> String) {
        #if DEBUG
        print(message())
        #endif
    }
    
    /// Gömülü maniler.json dosyasını yükler (15 kategori, 1.500 mani)
    private func loadLocalPool() {
        guard let url = Bundle.main.url(forResource: "maniler", withExtension: "json") else {
            self.localManiler = [
                Mani(category: NiyetCategory.hayat.rawValue, lines: [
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
            debugLog("Yerel mani havuzu yüklendi: \(self.localManiler.count) adet mani hazır.")
        } catch {
            debugLog("Yerel mani havuzu yüklenemedi: \(error)")
        }
    }
    
    /// Niyet çeker:
    /// Tercih özel mani ise önce günlük ücretsiz hak, o bittiyse satın alınmış ek hak kullanılır.
    /// Hata durumunda 1 kez yeniden dener; yine olmazsa ya da hak yoksa yerel havuzdan çeker.
    /// Hak yalnızca özel mani gerçekten geldiğinde düşülür.
    public func fetchNiyet(category: NiyetCategory, preferAI: Bool = true) async -> Mani {
        lastNotice = nil
        guard preferAI, isAIAvailable else { return getRandomLocalMani(category: category) }

        if QuotaManager.shared.hasRemainingQuota {
            for attempt in 1...2 {
                switch await fetchAIMani(category: category, pack: nil) {
                case .mani(let aiMani):
                    QuotaManager.shared.consumeAIQuota()
                    return aiMani
                case .offline:
                    // İnternet yoksa yeniden denemek boşuna; hemen geleneksel maniye geç
                    lastNotice = .offline
                    return getRandomLocalMani(category: category)
                case .packExhausted, .failed:
                    if attempt == 1 { debugLog("1. AI denemesi başarısız. 1 kez yeniden deneniyor...") }
                }
            }
            lastNotice = .unavailable
            return getRandomLocalMani(category: category)
        }

        // Günlük ücretsiz hak bitti: satın alınmış paket varsa onunla iste (sunucu paketi doğrular)
        let store = PurchaseManager.shared
        while let pack = store.nextPackForRequest() {
            var exhausted = false
            attempts: for _ in 1...2 {
                switch await fetchAIMani(category: category, pack: pack) {
                case .mani(let aiMani):
                    store.consumeCredit(from: pack.transactionID)
                    return aiMani
                case .packExhausted:
                    exhausted = true
                    break attempts
                case .offline:
                    lastNotice = .offline
                    return getRandomLocalMani(category: category)
                case .failed:
                    continue
                }
            }
            guard exhausted else {
                lastNotice = .unavailable
                break
            }
            // Sunucuya göre bu paket bitmiş: kapat, sıradaki pakete geç
            store.markExhausted(pack.transactionID)
        }
        // Ücretsiz hak da ek hak da yok: geleneksel mani verilir, kullanıcıya nedeni söylenir
        if lastNotice == nil { lastNotice = .noCredits }
        return getRandomLocalMani(category: category)
    }

    /// Son çekilişte özel mani istenip alınamadıysa nedeni (kartın altında kısa not olarak gösterilir)
    public enum AINotice: Equatable {
        /// İnternet bağlantısı yok
        case offline
        /// Sunucu ya da yapay zekâ hizmeti yanıt vermedi
        case unavailable
        /// Bugünkü ücretsiz özel haklar ve satın alınan ek haklar bitti
        case noCredits
    }

    @Published public private(set) var lastNotice: AINotice? = nil

    enum AIResult {
        case mani(Mani)
        /// Sunucu, gönderilen paketin haklarının bittiğini söyledi (HTTP 402)
        case packExhausted
        /// İnternet bağlantısı yok
        case offline
        case failed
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
    
    /// Özel maniyi önce sunucudan ister; sunucu tanımlı değilse geliştirme derlemesinde doğrudan Gemini'yi dener.
    private func fetchAIMani(category: NiyetCategory, pack: PurchasedPack?) async -> AIResult {
        if let url = backendURL {
            return await fetchFromBackend(url: url, category: category, pack: pack)
        }
        #if DEBUG
        if pack == nil, let key = debugApiKey {
            return await fetchFromGeminiDirect(category: category, key: key).map(AIResult.mani) ?? .failed
        }
        #endif
        return .failed
    }
    
    /// Tam 4 dolu satır ve makul uzunluk kontrolü
    private func validatedLines(_ rawLines: [String]) -> [String]? {
        let lines = rawLines.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard lines.count == 4, lines.allSatisfy({ !$0.isEmpty && $0.count <= 80 }) else {
            return nil
        }
        return lines
    }
    
    private static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff
    ]

    /// Sunucudaki /api/niyet ucuna bağlanır. İsim veya kişisel veri gönderilmez; kategori ve
    /// (ek hak kullanılıyorsa) Apple'ın imzaladığı satın alma kaydı gider.
    private func fetchFromBackend(url: URL, category: NiyetCategory, pack: PurchasedPack?) async -> AIResult {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 9.0
        
        var body: [String: String] = ["category": category.rawValue]
        if let pack { body["purchase"] = pack.jws }
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else { return .failed }
            if httpResponse.statusCode == 402, pack != nil { return .packExhausted }
            guard httpResponse.statusCode == 200 else { return .failed }
            
            let decoded = try JSONDecoder().decode(AINiyetResponse.self, from: data)
            guard let lines = validatedLines(decoded.lines) else { return .failed }
            return .mani(Mani(category: category.rawValue, lines: lines, source: "ai"))
        } catch let urlError as URLError where Self.offlineCodes.contains(urlError.code) {
            debugLog("İnternet bağlantısı yok: \(urlError.code)")
            return .offline
        } catch {
            debugLog("Sunucu bağlantı hatası: \(error.localizedDescription)")
            return .failed
        }
    }
    
    #if DEBUG
    /// Secrets.plist dosyasından GEMINI_API_KEY anahtarını okur (yalnızca geliştirme derlemesi)
    private func loadDebugApiKeyFromSecrets() {
        guard let url = Bundle.main.url(forResource: "Secrets", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
              let key = plist["GEMINI_API_KEY"] as? String,
              !key.isEmpty,
              key != "BURAYA_GEMINI_API_KEY_GELECEK" else {
            self.debugApiKey = nil
            return
        }
        self.debugApiKey = key
    }
    
    /// Doğrudan Gemini API'ye bağlanır (yalnızca geliştirme derlemesi; anahtar adres yerine başlıkta gider)
    private func fetchFromGeminiDirect(category: NiyetCategory, key: String) async -> Mani? {
        let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/\(debugModelName):generateContent"
        guard let url = URL(string: endpoint) else { return nil }
        
        let theme = category.promptTheme
        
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
        request.setValue(key, forHTTPHeaderField: "x-goog-api-key")
        request.timeoutInterval = 7.0
        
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
                  let rawLines = parsed["lines"] as? [String],
                  let lines = validatedLines(rawLines) else {
                return nil
            }
            
            return Mani(category: category.rawValue, lines: lines, source: "ai")
        } catch {
            debugLog("Gemini bağlantı hatası: \(error.localizedDescription)")
            return nil
        }
    }
    #endif
}
