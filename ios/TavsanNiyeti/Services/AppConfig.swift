import Foundation

/// Uygulama genelindeki sabit ayarlar
public enum AppConfig {
    /// Uygulamanın App Store adresi (QR kod ve paylaşım metninde kullanılır).
    /// App Store Connect'te uygulama kaydı açılınca gerçek adresle değiştirilmelidir:
    /// https://apps.apple.com/app/id<APPLE_ID>
    public static let appStoreURL = "https://apps.apple.com/app/tavsan-niyeti"

    /// Destek ve "Uygunsuz mu? Bildir" e-postalarının gideceği adres.
    /// YAYINDAN ÖNCE gerçek destek adresiyle değiştirilmeli (App Store Connect'teki destek adresiyle aynı olmalı).
    public static let supportEmail = "burakaydin160@gmail.com"

    /// Destek adresine konu ve gövdesi dolu bir e-posta bağlantısı
    public static func supportMailURL(subject: String, body: String = "") -> URL? {
        var parts = URLComponents()
        parts.scheme = "mailto"
        parts.path = supportEmail
        parts.queryItems = [URLQueryItem(name: "subject", value: subject)]
        if !body.isEmpty { parts.queryItems?.append(URLQueryItem(name: "body", value: body)) }
        return parts.url
    }

    /// Özel mani üreten sunucunun adresi (Info.plist > NiyetAPIURL).
    /// Boşsa veya https değilse nil döner; bu durumda yayın sürümünde yalnızca yerel maniler kullanılır.
    public static var niyetAPIURL: URL? {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "NiyetAPIURL") as? String else {
            return nil
        }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let url = URL(string: trimmed), url.scheme == "https" else {
            return nil
        }
        return url
    }
}
