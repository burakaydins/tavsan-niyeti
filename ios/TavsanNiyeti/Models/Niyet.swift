import Foundation

public enum NiyetCategory: String, CaseIterable, Identifiable, Codable {
    case ask, cilve, hayat, `is`, para, flort, tutku, ayrilik
    case dostluk, ihanet, dedikodu, itiraf, mizah, gece, motivasyon
    
    public var id: String { rawValue }
    
    public var title: String {
        switch self {
        case .ask: return "Aşk"
        case .cilve: return "Cilve"
        case .hayat: return "Hayat"
        case .is: return "İş"
        case .para: return "Para"
        case .flort: return "Flört"
        case .tutku: return "Tutku"
        case .ayrilik: return "Ayrılık"
        case .dostluk: return "Dostluk"
        case .ihanet: return "İhanet"
        case .dedikodu: return "Dedikodu"
        case .itiraf: return "İtiraf"
        case .mizah: return "Mizah"
        case .gece: return "Gece"
        case .motivasyon: return "Motivasyon"
        }
    }
    
    /// Kategori düğmesindeki SF Symbol
    public var icon: String {
        switch self {
        case .ask: return "heart"
        case .cilve: return "mouth"
        case .hayat: return "leaf"
        case .is: return "briefcase"
        case .para: return "turkishlirasign.circle"
        case .flort: return "message"
        case .tutku: return "flame"
        case .ayrilik: return "heart.slash"
        case .dostluk: return "person.2"
        case .ihanet: return "bolt.heart"
        case .dedikodu: return "bubble.left.and.bubble.right"
        case .itiraf: return "envelope"
        case .mizah: return "face.smiling"
        case .gece: return "moon"
        case .motivasyon: return "mountain.2"
        }
    }
    
    /// Özel mani isteminde kullanılan konu (sunucudaki backend/api/niyet.js ile aynı tutulmalı)
    public var promptTheme: String {
        switch self {
        case .ask: return "Aşk, sevda, gönül işleri ve kavuşma üzerine"
        case .cilve: return "Naz, cilve, şakacı kur yapma ve tatlı atışma üzerine"
        case .hayat: return "Hayat, sabır, umut ve insanın yolculuğu üzerine"
        case .is: return "İş, emek, çalışma, helal rızık ve başarı üzerine"
        case .para: return "Para, bereket, kazanç, tutumluluk ve kısmet üzerine"
        case .flort: return "Flört, ilk tanışma, göz göze gelme ve heyecan üzerine"
        case .tutku: return "Tutku, yakıcı sevda, özlem ve deli gönül üzerine"
        case .ayrilik: return "Ayrılık, hasret, gurbet ve geride kalan hatıralar üzerine"
        case .dostluk: return "Dostluk, vefa, arkadaşlık ve dayanışma üzerine"
        case .ihanet: return "Vefasızlık, kırılan güven ve gönül kırgınlığı üzerine"
        case .dedikodu: return "Mahalle dedikodusu, laf taşıma ve meraklı komşular üzerine, şakacı bir dille"
        case .itiraf: return "Söylenemeyen sözler, gizli sevgi ve gönülden itiraf üzerine"
        case .mizah: return "Gündelik hayatın komik halleri ve tatlı sakarlıklar üzerine, güldüren bir dille"
        case .gece: return "Gece, ay, yıldızlar, uykusuzluk ve sessizlik üzerine"
        case .motivasyon: return "Azim, cesaret, vazgeçmemek ve yeni başlangıçlar üzerine"
        }
    }
    
    /// Kayıtlı bir maninin kategori kimliği için ikon ve başlık.
    /// Eski sürümde kaydedilmiş favoriler (genel, kariyer, sans) de düzgün görünsün diye eski kimlikleri tanır.
    public static func label(for rawValue: String) -> (icon: String, title: String) {
        if let cat = NiyetCategory(rawValue: rawValue) { return (cat.icon, cat.title) }
        switch rawValue {
        case "kariyer": return ("briefcase", "İş & Gelecek")
        case "sans": return ("leaf", "Şans & Kısmet")
        case "genel": return ("sparkles", "Genel")
        default: return ("sparkles", rawValue.capitalized)
        }
    }
}

public struct Mani: Identifiable, Codable {
    public let id: String
    public let category: String
    public let lines: [String]
    public var source: String? = "local"
    public var date: Date? = Date()
    
    public init(id: String = UUID().uuidString, category: String, lines: [String], source: String? = "local", date: Date? = Date()) {
        self.id = id
        self.category = category
        self.lines = lines
        self.source = source
        self.date = date
    }
}

public struct ManiPoolResponse: Codable {
    public let maniler: [Mani]
}

public struct AINiyetResponse: Codable {
    public let lines: [String]
    public let source: String
    public let category: String
}
