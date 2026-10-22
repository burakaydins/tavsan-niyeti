import Foundation
import SwiftUI

@MainActor
public final class QuotaManager: ObservableObject {
    public static let shared = QuotaManager()
    
    public let dailyMaxAIQuota: Int = 3 // SRS v2: Günlük AI Niyet Hakkı
    
    private let usedQuotaKey = "used_ai_quota_count"
    private let lastQuotaDateKey = "last_ai_quota_date"
    
    @Published public var remainingAIQuota: Int = 3
    
    public init() {
        checkAndResetDailyQuota()
    }
    
    /// Gün değiştiyse kotayı 3'e sıfırlar, aksi halde kalan kotayı yükler
    public func checkAndResetDailyQuota() {
        let lastDate = UserDefaults.standard.object(forKey: lastQuotaDateKey) as? Date ?? Date.distantPast
        
        if !Calendar.current.isDateInToday(lastDate) {
            // Yeni gün! Kotayı sıfırla
            UserDefaults.standard.set(0, forKey: usedQuotaKey)
            UserDefaults.standard.set(Date(), forKey: lastQuotaDateKey)
            self.remainingAIQuota = dailyMaxAIQuota
        } else {
            let used = UserDefaults.standard.integer(forKey: usedQuotaKey)
            self.remainingAIQuota = max(0, dailyMaxAIQuota - used)
        }
    }
    
    /// AI kotası var mı kontrol eder
    public var hasRemainingQuota: Bool {
        checkAndResetDailyQuota()
        return remainingAIQuota > 0
    }
    
    /// Bir adet AI kotası harcar
    public func consumeAIQuota() {
        checkAndResetDailyQuota()
        let used = UserDefaults.standard.integer(forKey: usedQuotaKey) + 1
        UserDefaults.standard.set(used, forKey: usedQuotaKey)
        UserDefaults.standard.set(Date(), forKey: lastQuotaDateKey)
        self.remainingAIQuota = max(0, dailyMaxAIQuota - used)
    }
}
