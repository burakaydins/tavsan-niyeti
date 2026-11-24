import SwiftUI

/// Figma "Temeller" sayfasındaki renkler ve yazı stilleri
enum Theme {
    static let krem = Color(hex: 0xF6EEDF)        // Ana arka plan
    static let parsomen = Color(hex: 0xEADBC2)    // Gradyan alt ton
    static let kart = Color(hex: 0xFFFAF0)        // Mani kartı yüzeyi
    static let metin = Color(hex: 0x2E1E15)       // Ana metin
    static let vurgu = Color(hex: 0x6B3F26)       // Başlık, vurgu, seçili çip
    static let ikincil = Color(hex: 0x8C6E55)     // İkincil metin
    static let kenar = Color(hex: 0xE0CDB0)       // Kenarlık, ayraç
    static let muhur = Color(hex: 0xA8322A)       // Balmumu mühür, birincil buton
    static let muhurKoyu = Color(hex: 0x7E211B)   // Buton alt tonu
    static let altin = Color(hex: 0xB98B3E)       // Süsleme, yıldız
    static let nazar = Color(hex: 0x2F4C80)       // Özel Kısmet
    static let nazarZemin = Color(hex: 0xE3E9F4)  // Özel Kısmet zemini
    static let etiketZemin = Color(hex: 0xEBDDC6) // Kategori etiketi zemini

    static var background: some View {
        LinearGradient(colors: [krem, parsomen.opacity(0.7)], startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }

    /// Ekran başlığı ("Maniler", "Favoriler"...)
    static func screenTitle(_ size: CGFloat = 32) -> Font { .system(size: size, weight: .bold, design: .serif) }
    /// Ekran alt başlığı (italik)
    static let screenSubtitle = Font.system(.subheadline, design: .serif).italic()
    /// Mani dizesi (italik serif)
    static func maniLine(_ style: Font.TextStyle = .title3) -> Font { .system(style, design: .serif).italic() }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

extension NiyetCategory {
    /// Maniler ızgarasındaki ikon dairesinin rengi
    var tint: Color {
        switch self {
        case .ask, .cilve, .flort, .tutku: return Theme.muhur
        case .ayrilik, .itiraf, .gece: return Theme.nazar
        default: return Theme.vurgu
        }
    }
}

// MARK: - Logo

/// Uygulama ikonundaki tavşan başı (BrandMark görseli) ve yanında "Tavşan Niyeti" yazısı
struct BrandLogo: View {
    var size: CGFloat = 30
    var showsTitle: Bool = true

    var body: some View {
        HStack(spacing: 8) {
            Image("BrandMark")
                .resizable()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
                .accessibilityHidden(true)
            if showsTitle {
                Text("Tavşan Niyeti")
                    .font(.system(size: size * 0.7, weight: .semibold, design: .serif))
                    .foregroundColor(Theme.metin)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Tavşan Niyeti")
    }
}

// MARK: - Ortak parçalar

/// Kategori ya da kaynak etiketi (ör. "♡ Aşk", "✦ Özel Kısmet")
struct TagChip: View {
    let icon: String
    let title: String
    var foreground: Color = Theme.vurgu
    var background: Color = Theme.etiketZemin

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.caption2.weight(.semibold))
            Text(title)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .fixedSize()
        }
        .foregroundColor(foreground)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(background)
        .clipShape(Capsule())
    }
}

/// Mani kartlarındaki "—— ✦ ——" süs ayracı
struct OrnamentDivider: View {
    var body: some View {
        HStack(spacing: 6) {
            Rectangle().frame(height: 1).foregroundColor(Theme.kenar)
            Image(systemName: "sparkle").font(.system(size: 8)).foregroundColor(Theme.altin)
            Rectangle().frame(height: 1).foregroundColor(Theme.kenar)
        }
        .accessibilityHidden(true)
    }
}

/// Kırmızı birincil buton stili ("Niyet Çek")
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(
                LinearGradient(colors: [Theme.muhur, Theme.muhurKoyu], startPoint: .top, endPoint: .bottom)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: Theme.muhurKoyu.opacity(0.3), radius: 8, y: 4)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

/// Ekran başlığı + italik alt başlık
struct ScreenHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(Theme.screenTitle())
                .foregroundColor(Theme.metin)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(Theme.screenSubtitle)
                .foregroundColor(Theme.ikincil)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension View {
    /// iPad gibi geniş ekranlarda içerik ortada, okunur genişlikte kalır; iPhone'da etkisizdir
    func readableContent(maxWidth: CGFloat = 640) -> some View {
        self.frame(maxWidth: maxWidth).frame(maxWidth: .infinity)
    }
}
