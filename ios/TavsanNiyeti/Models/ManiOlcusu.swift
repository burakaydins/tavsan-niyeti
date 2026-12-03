import Foundation

/// Mani ölçüsü: dört dize, her dize 7 hece, 1., 2. ve 4. dizeler kafiyeli (a a b a).
/// Kurallar content/kontrol.py ile aynıdır; Mani Atölyesi yazarken bunlarla denetler.
enum ManiOlcusu {
    static let heceSayisi = 7
    /// Her dizenin kafiye harfi
    static let duzen = ["A", "A", "B", "A"]

    private static let tr = Locale(identifier: "tr_TR")
    private static let unluler = Set("aeıioöuüâîû")

    /// Türkçede her ünlü bir hecedir
    static func hece(_ metin: String) -> Int {
        metin.lowercased(with: tr).reduce(0) { $0 + (unluler.contains($1) ? 1 : 0) }
    }

    /// Bir dizenin hecelenmiş hali: "Kahve fincanı" → "Kah·ve fin·ca·nı"
    static func hecele(_ dize: String) -> String {
        dize.split(separator: " ").map { heceleKelime(String($0)) }.joined(separator: " ")
    }

    private static func heceleKelime(_ kelime: String) -> String {
        let harfler = Array(kelime)
        let yerler = harfler.indices.filter { hece(String(harfler[$0])) > 0 }
        guard yerler.count > 1 else { return kelime }
        // İki ünlü arasındaki son ünsüz yeni heceye geçer
        var kesim = Set<Int>()
        for (onceki, sonraki) in zip(yerler, yerler.dropFirst()) {
            kesim.insert(sonraki - onceki == 1 ? sonraki : sonraki - 1)
        }
        return harfler.indices.reduce(into: "") { sonuc, i in
            if kesim.contains(i) { sonuc += "·" }
            sonuc.append(harfler[i])
        }
    }

    /// Dizenin son iki harfi; sert ve yumuşak ünsüzler bir sayılır (yakada / sokakta)
    static func kafiyeAnahtari(_ dize: String) -> String? {
        let harfler = dize.lowercased(with: tr).filter(\.isLetter)
        guard harfler.count >= 2 else { return nil }
        let esler: [Character: Character] = ["t": "d", "ç": "c", "p": "b", "k": "g", "ğ": "g", "â": "a", "î": "i", "û": "u"]
        return String(harfler.suffix(2).map { esler[$0] ?? $0 })
    }

    static func kafiyeli(_ a: String, _ b: String) -> Bool {
        guard let x = kafiyeAnahtari(a), let y = kafiyeAnahtari(b) else { return false }
        return x == y
    }

    /// Dizenin noktalamasız, küçük harfli son kelimesi
    static func sonKelime(_ dize: String) -> String {
        (dize.split(separator: " ").last.map(String.init) ?? "").lowercased(with: tr).filter(\.isLetter)
    }

    /// Dört dizenin ölçüsü ve kafiyesi tam mı?
    static func tamam(_ dizeler: [String]) -> Bool {
        dizeler.count == 4
            && dizeler.allSatisfy { hece($0) == heceSayisi }
            && kafiyeli(dizeler[0], dizeler[1])
            && kafiyeli(dizeler[0], dizeler[3])
    }
}

/// Kafiye önerileri: uygulamadaki manilerin dize sonu kelimelerinden kurulur, internet gerekmez
struct KafiyeSozlugu {
    private var kelimeler: [String: [String]] = [:]

    init(maniler: [Mani]) {
        var sayac: [String: Int] = [:]
        for dize in maniler.flatMap(\.lines) {
            let kelime = ManiOlcusu.sonKelime(dize)
            if kelime.count >= 3 { sayac[kelime, default: 0] += 1 }
        }
        for (kelime, _) in sayac.sorted(by: { ($0.value, $1.key) > ($1.value, $0.key) }) {
            if let anahtar = ManiOlcusu.kafiyeAnahtari(kelime) { kelimeler[anahtar, default: []].append(kelime) }
        }
    }

    /// `ornek` dizesiyle kafiyeli, en çok `enCokHece` heceli kelimeler; kalan heceyi tam dolduranlar önde
    func oneriler(ornek: String, enCokHece: Int, haric: Set<String>, sayi: Int = 12) -> [String] {
        guard let anahtar = ManiOlcusu.kafiyeAnahtari(ornek), enCokHece > 0 else { return [] }
        let uygun = (kelimeler[anahtar] ?? []).filter { !haric.contains($0) && ManiOlcusu.hece($0) <= enCokHece }
        let tam = uygun.filter { ManiOlcusu.hece($0) == enCokHece }
        let kisa = uygun.filter { ManiOlcusu.hece($0) < enCokHece }
        return Array((tam + kisa).prefix(sayi))
    }
}
