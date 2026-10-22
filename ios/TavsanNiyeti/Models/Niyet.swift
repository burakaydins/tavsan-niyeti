import Foundation

public enum NiyetCategory: String, CaseIterable, Identifiable, Codable {
    case genel = "genel"
    case ask = "ask"
    case kariyer = "kariyer"
    case sans = "sans"
    
    public var id: String { rawValue }
    
    public var title: String {
        switch self {
        case .genel: return "Genel"
        case .ask: return "Aşk & Gönül"
        case .kariyer: return "İş & Gelecek"
        case .sans: return "Şans & Kısmet"
        }
    }
    
    public var icon: String {
        switch self {
        case .genel: return "sparkles"
        case .ask: return "heart.fill"
        case .kariyer: return "briefcase.fill"
        case .sans: return "clover"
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
