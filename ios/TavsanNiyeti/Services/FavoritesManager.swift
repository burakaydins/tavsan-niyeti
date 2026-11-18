import Foundation
import SwiftUI

@MainActor
public final class FavoritesManager: ObservableObject {
    public static let shared = FavoritesManager()
    
    private let favoritesKey = "saved_favorites_maniler"
    private let historyKey = "saved_history_maniler"
    
    @Published public var favorites: [Mani] = []
    @Published public var history: [Mani] = []
    
    public init() {
        loadData()
    }
    
    private func loadData() {
        if let favData = UserDefaults.standard.data(forKey: favoritesKey),
           let decodedFavs = try? JSONDecoder().decode([Mani].self, from: favData) {
            self.favorites = decodedFavs
        }
        
        if let histData = UserDefaults.standard.data(forKey: historyKey),
           let decodedHist = try? JSONDecoder().decode([Mani].self, from: histData) {
            self.history = decodedHist
        }
    }
    
    private func saveFavorites() {
        if let encoded = try? JSONEncoder().encode(favorites) {
            UserDefaults.standard.set(encoded, forKey: favoritesKey)
        }
    }
    
    private func saveHistory() {
        if let encoded = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(encoded, forKey: historyKey)
        }
    }
    
    public func isFavorite(mani: Mani) -> Bool {
        favorites.contains(where: { $0.lines == mani.lines })
    }
    
    public func toggleFavorite(mani: Mani) {
        if let index = favorites.firstIndex(where: { $0.lines == mani.lines }) {
            favorites.remove(at: index)
        } else {
            var item = mani
            item.date = Date()
            favorites.insert(item, at: 0)
        }
        saveFavorites()
    }
    
    public func addToHistory(mani: Mani) {
        // En son çekilen niyet en başta durur (Maksimum 50 adet)
        var item = mani
        item.date = Date()
        history.removeAll(where: { $0.lines == mani.lines })
        history.insert(item, at: 0)
        if history.count > 50 {
            history.removeLast()
        }
        saveHistory()
    }
    
    public func removeFromFavorites(at offsets: IndexSet) {
        favorites.remove(atOffsets: offsets)
        saveFavorites()
    }
    
    public func removeFromHistory(at offsets: IndexSet) {
        history.remove(atOffsets: offsets)
        saveHistory()
    }
    
    public func removeFromHistory(mani: Mani) {
        history.removeAll(where: { $0.id == mani.id })
        saveHistory()
    }

    public func clearAllHistory() {
        history.removeAll()
        saveHistory()
    }
}
