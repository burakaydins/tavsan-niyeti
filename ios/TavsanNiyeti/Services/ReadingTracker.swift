import Foundation

/// Hangi geleneksel manilerin okunduğunu (zarftan çıktığını ya da kütüphanede açıldığını) tutar.
/// Kütüphanedeki "okundu" işaretleri ve kategori ilerlemesi buradan gelir. Yalnızca telefonda saklanır.
@MainActor
final class ReadingTracker: ObservableObject {
    static let shared = ReadingTracker()

    @Published private(set) var readIDs: Set<String> = []
    private let storageKey = "read_mani_ids"

    private init() {
        readIDs = Set(UserDefaults.standard.stringArray(forKey: storageKey) ?? [])
    }

    func isRead(_ mani: Mani) -> Bool { readIDs.contains(mani.id) }

    /// Yalnızca yerel havuzdaki maniler sayılır (kimlikleri "ask-001" gibi kalıcıdır)
    func markRead(_ mani: Mani) {
        guard mani.source != "ai", mani.source != "user", !readIDs.contains(mani.id), mani.id.contains("-") else { return }
        readIDs.insert(mani.id)
        UserDefaults.standard.set(Array(readIDs), forKey: storageKey)
    }

    func readCount(in category: NiyetCategory) -> Int {
        readIDs.reduce(0) { $0 + ($1.hasPrefix(category.rawValue + "-") ? 1 : 0) }
    }
}
