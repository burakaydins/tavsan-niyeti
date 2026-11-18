import Foundation
import UserNotifications
import UIKit

/// Günlük hatırlatma bildirimi. Tamamen telefonda hazırlanır; sunucuya hiçbir şey gönderilmez.
/// İzin yalnızca kullanıcı Profil'deki anahtarı açtığında istenir.
@MainActor
final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published private(set) var isEnabled: Bool
    /// Kullanıcı bildirim iznini reddetmiş (ya da Ayarlar'dan kapatmış)
    @Published private(set) var isDenied = false
    @Published private(set) var time: Date

    private let center = UNUserNotificationCenter.current()
    private let enabledKey = "reminder_enabled"
    private let hourKey = "reminder_hour"
    private let minuteKey = "reminder_minute"
    private let identifierPrefix = "gunluk-niyet-"

    /// Haftanın her günü için ayrı metin (1 = Pazar … 7 = Cumartesi)
    private let messages: [Int: String] = [
        1: "Pazar keyfine bir mani ekle. Tavşan zarfı uzatıyor.",
        2: "Haftaya bir maniyle başla. Tavşan sandığı hazırladı.",
        3: "Bugün hangi zarf senin? Tavşan seni bekliyor.",
        4: "Bugünkü özel mani hakların yenilendi. Bir niyet tut, zarfı çek.",
        5: "Aşk mı, dostluk mu, gece mi? Bugün hangi kategoriden çekeceksin?",
        6: "Bir mani bir gönül ferahlatır. Bugünkü zarfın hazır.",
        7: "Hafta sonu geldi. Sandıkta senin için bir mani var."
    ]

    private init() {
        let defaults = UserDefaults.standard
        isEnabled = defaults.bool(forKey: enabledKey)
        let hour = defaults.object(forKey: hourKey) as? Int ?? 20
        let minute = defaults.object(forKey: minuteKey) as? Int ?? 0
        time = Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
    }

    /// İzin durumunu tazeler. İzin Ayarlar'dan kapatıldıysa hatırlatma da kapalı görünür.
    func refreshStatus() async {
        let settings = await center.notificationSettings()
        isDenied = settings.authorizationStatus == .denied
        if isDenied && isEnabled {
            setStoredEnabled(false)
            center.removePendingNotificationRequests(withIdentifiers: identifiers)
        } else if isEnabled {
            schedule()
        }
    }

    /// Hatırlatmayı açar ya da kapatır. Açarken izin ister; izin verilmezse kapalı kalır.
    func setEnabled(_ enabled: Bool) async {
        guard enabled else {
            setStoredEnabled(false)
            center.removePendingNotificationRequests(withIdentifiers: identifiers)
            return
        }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        isDenied = !granted
        setStoredEnabled(granted)
        if granted { schedule() }
    }

    func setTime(_ newTime: Date) {
        time = newTime
        let parts = Calendar.current.dateComponents([.hour, .minute], from: newTime)
        UserDefaults.standard.set(parts.hour ?? 20, forKey: hourKey)
        UserDefaults.standard.set(parts.minute ?? 0, forKey: minuteKey)
        if isEnabled { schedule() }
    }

    func openSystemSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }

    private var identifiers: [String] { (1...7).map { "\(identifierPrefix)\($0)" } }

    private func setStoredEnabled(_ value: Bool) {
        isEnabled = value
        UserDefaults.standard.set(value, forKey: enabledKey)
    }

    /// Haftanın her günü için seçilen saatte tekrarlayan bir bildirim kurar
    private func schedule() {
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
        for weekday in 1...7 {
            let content = UNMutableNotificationContent()
            content.title = "Tavşan Niyeti"
            content.body = messages[weekday] ?? "Bugünkü manin zarfta seni bekliyor."
            content.sound = .default

            var date = DateComponents()
            date.weekday = weekday
            date.hour = parts.hour
            date.minute = parts.minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
            center.add(UNNotificationRequest(identifier: "\(identifierPrefix)\(weekday)", content: content, trigger: trigger))
        }
    }
}
