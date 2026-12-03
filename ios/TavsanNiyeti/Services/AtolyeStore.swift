import Foundation

/// Mani Atölyesi'nin verisi: yazılmakta olan taslak ve kaydedilen maniler. Yalnızca telefonda saklanır.
@MainActor
final class AtolyeStore: ObservableObject {
    static let shared = AtolyeStore()

    struct Taslak: Codable, Equatable {
        var dizeler = ["", "", "", ""]
        var kategori: NiyetCategory = .ask
        /// Kayıtlı bir mani düzenleniyorsa onun kimliği
        var duzenlenen: String? = nil
        var bos: Bool { dizeler.allSatisfy { $0.trimmingCharacters(in: .whitespaces).isEmpty } }
    }

    @Published private(set) var maniler: [Mani] = []
    @Published var taslak = Taslak() { didSet { yaz(taslak, taslakKey) } }

    /// Dize başına üst sınır; zarf bağlantısı ve kart düzeni buna göre
    static let enUzunDize = 60

    private let manilerKey = "atolye_maniler"
    private let taslakKey = "atolye_taslak"

    private init() {
        maniler = oku([Mani].self, manilerKey) ?? []
        if let kayitli = oku(Taslak.self, taslakKey), kayitli.dizeler.count == 4 { taslak = kayitli }
    }

    /// Taslağı kaydeder (düzenlemeyse eskisinin yerine), taslağı boşaltır ve kaydedilen maniyi döndürür
    func kaydet() -> Mani {
        let mani = Mani(
            id: taslak.duzenlenen ?? UUID().uuidString,
            category: taslak.kategori.rawValue,
            lines: taslak.dizeler.map { $0.trimmingCharacters(in: .whitespaces) },
            source: "user"
        )
        maniler.removeAll { $0.id == mani.id }
        maniler.insert(mani, at: 0)
        yaz(maniler, manilerKey)
        taslak = Taslak(kategori: taslak.kategori)
        return mani
    }

    func duzenle(_ mani: Mani) {
        taslak = Taslak(dizeler: mani.lines, kategori: NiyetCategory(rawValue: mani.category) ?? .ask, duzenlenen: mani.id)
    }

    func sil(_ mani: Mani) {
        maniler.removeAll { $0.id == mani.id }
        yaz(maniler, manilerKey)
        if taslak.duzenlenen == mani.id { taslak.duzenlenen = nil }
    }

    private func oku<T: Decodable>(_ tur: T.Type, _ key: String) -> T? {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(tur, from: $0) }
    }

    private func yaz<T: Encodable>(_ deger: T, _ key: String) {
        if let data = try? JSONEncoder().encode(deger) { UserDefaults.standard.set(data, forKey: key) }
    }
}

/// Arkadaşa gönderilen zarf bağlantısı. Mani adresin # sonrasında durur; tarayıcı bu kısmı sunucuya göndermez.
enum ZarfBaglantisi {
    private struct Icerik: Encodable {
        let d: [String]
        let kime: String
        let kimden: String
    }

    static func url(mani: Mani, kime: String, kimden: String) -> URL? {
        guard let sunucu = AppConfig.niyetAPIURL,
              let data = try? JSONEncoder().encode(Icerik(d: mani.lines, kime: kime, kimden: kimden)) else { return nil }
        let kod = data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        var parca = URLComponents()
        parca.scheme = "https"
        parca.host = sunucu.host
        parca.path = "/zarf.html"
        parca.fragment = kod
        return parca.url
    }
}
