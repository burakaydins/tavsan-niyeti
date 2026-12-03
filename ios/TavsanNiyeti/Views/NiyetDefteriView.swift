import SwiftUI

// Favoriler ve Geçmiş sekmeleri (eski "Niyet Defterim" sayfasının yerini aldı)

/// Defter sekmesi: Favoriler ve Geçmiş tek yerde
struct DefterView: View {
    @State private var gecmis = false

    var body: some View {
        Group {
            if gecmis { GecmisView() } else { FavorilerView() }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            Picker("Defter", selection: $gecmis) {
                Text("Favoriler").tag(false)
                Text("Geçmiş").tag(true)
            }
            .pickerStyle(.segmented)
            .readableContent()
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .background(Theme.krem)
        }
    }
}

// MARK: - Favoriler

struct FavorilerView: View {
    @ObservedObject private var manager = FavoritesManager.shared
    @EnvironmentObject private var router: AppRouter
    /// nil: Tümü
    @State private var filter: String? = nil

    /// Favorilerde geçen kategoriler, ilk görülme sırasıyla
    private var categoriesInFavorites: [String] {
        var seen = Set<String>()
        return manager.favorites.map(\.category).filter { seen.insert($0).inserted }
    }

    private var filtered: [Mani] {
        guard let filter else { return manager.favorites }
        return manager.favorites.filter { $0.category == filter }
    }

    var body: some View {
        ZStack {
            Theme.background
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ScreenHeader(
                        title: "Favoriler",
                        subtitle: manager.favorites.isEmpty
                            ? "Beğendiğin maniler burada saklanır"
                            : "\(manager.favorites.count) mani kalbinde saklı"
                    )

                    if manager.favorites.isEmpty {
                        EmptyStateView(
                            icon: "heart",
                            title: "Henüz favorin yok",
                            message: "Açılan mani kartındaki kalbe dokununca mani buraya eklenir.",
                            actionTitle: "Niyet Çek"
                        ) { router.tab = .niyet }
                    } else {
                        filterBar
                        LazyVStack(spacing: 12) {
                            ForEach(filtered) { mani in
                                ManiListCard(mani: mani, trailingText: Self.dayLabel(mani.date))
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            manager.toggleFavorite(mani: mani)
                                        } label: {
                                            Label("Favorilerden çıkar", systemImage: "heart.slash")
                                        }
                                    }
                            }
                        }
                    }
                }
                .readableContent()
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 24)
            }
        }
        .onChange(of: manager.favorites.count) { _ in
            // Seçili kategoride favori kalmadıysa Tümü'ne dön
            if let filter, !categoriesInFavorites.contains(filter) { self.filter = nil }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "Tümü", value: nil)
                ForEach(categoriesInFavorites, id: \.self) { raw in
                    filterChip(title: NiyetCategory.label(for: raw).title, value: raw)
                }
            }
        }
    }

    private func filterChip(title: String, value: String?) -> some View {
        let isSelected = filter == value
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) { filter = value }
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(isSelected ? .white : Theme.metin)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? Theme.vurgu : Color.white)
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(isSelected ? Color.clear : Theme.kenar, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// "Bugün", "Dün" ya da "14 Kas"
    static func dayLabel(_ date: Date?) -> String {
        guard let date else { return "" }
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "Bugün" }
        if cal.isDateInYesterday(date) { return "Dün" }
        return DateFormats.shortDay.string(from: date)
    }
}

// MARK: - Geçmiş

struct GecmisView: View {
    @ObservedObject private var manager = FavoritesManager.shared
    @EnvironmentObject private var router: AppRouter
    @State private var confirmClear = false

    /// Geçmişi güne göre gruplar (en yeni gün en üstte)
    private var sections: [(title: String, items: [Mani])] {
        let cal = Calendar.current
        var result: [(String, [Mani])] = []
        var currentDay: Date? = nil
        for mani in manager.history {
            let day = cal.startOfDay(for: mani.date ?? .distantPast)
            if day != currentDay {
                currentDay = day
                result.append((Self.sectionTitle(day), []))
            }
            result[result.count - 1].1.append(mani)
        }
        return result
    }

    var body: some View {
        ZStack {
            Theme.background
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ScreenHeader(title: "Geçmiş", subtitle: "Çektiğin her zarf burada")

                    if manager.history.isEmpty {
                        EmptyStateView(
                            icon: "clock",
                            title: "Henüz zarf çekmedin",
                            message: "Çektiğin son 50 mani burada saklanır.",
                            actionTitle: "Niyet Çek"
                        ) { router.tab = .niyet }
                    } else {
                        ForEach(Array(sections.enumerated()), id: \.offset) { index, section in
                            HStack {
                                Text(section.title.uppercased(with: Locale(identifier: "tr_TR")))
                                    .font(.caption.weight(.semibold))
                                    .tracking(0.8)
                                    .foregroundColor(Theme.ikincil)
                                Spacer()
                                if index == 0 {
                                    Button("Temizle") { confirmClear = true }
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(Theme.muhur)
                                }
                            }
                            .padding(.top, index == 0 ? 0 : 8)

                            ForEach(section.items) { mani in
                                ManiListCard(mani: mani, trailingText: Self.timeLabel(mani.date))
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            manager.removeFromHistory(mani: mani)
                                        } label: {
                                            Label("Geçmişten sil", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                }
                .readableContent()
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 24)
            }
        }
        .confirmationDialog("Geçmiş silinsin mi?", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Geçmişi temizle", role: .destructive) { manager.clearAllHistory() }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Favorilerin silinmez.")
        }
    }

    private static func sectionTitle(_ day: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(day) { return "Bugün" }
        if cal.isDateInYesterday(day) { return "Dün" }
        return DateFormats.longDay.string(from: day)
    }

    private static func timeLabel(_ date: Date?) -> String {
        guard let date else { return "" }
        return DateFormats.time.string(from: date)
    }
}

// MARK: - Ortak parçalar

enum DateFormats {
    private static func make(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.setLocalizedDateFormatFromTemplate(format)
        return f
    }
    static let shortDay = make("d MMM")
    static let longDay = make("d MMMM")
    static let time = make("HH:mm")
}

/// Favoriler ve Geçmiş'teki mani kartı: kategori etiketi, tarih/saat, kalp ve italik dizeler
struct ManiListCard: View {
    let mani: Mani
    let trailingText: String
    @ObservedObject private var manager = FavoritesManager.shared

    private var isAI: Bool { mani.source == "ai" }

    var body: some View {
        let label = NiyetCategory.label(for: mani.category)
        let isFavorite = manager.isFavorite(mani: mani)

        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                TagChip(icon: label.icon, title: label.title)
                if isAI {
                    TagChip(icon: "sparkles", title: "Özel Kısmet", foreground: Theme.nazar, background: Theme.nazarZemin)
                }
                if mani.source == "user" {
                    TagChip(icon: "pencil", title: "Senin manin")
                }
                Spacer(minLength: 4)
                Text(trailingText)
                    .font(.caption)
                    .foregroundColor(Theme.ikincil)
                SpeakButton(mani: mani, size: 15, frame: 32)
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    manager.toggleFavorite(mani: mani)
                } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.subheadline)
                        .foregroundColor(isFavorite ? Theme.muhur : Theme.ikincil)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isFavorite ? "Favorilerden çıkar" : "Favorilere ekle")
            }

            HStack(alignment: .top, spacing: 12) {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(isAI ? Theme.nazar : Theme.altin)
                    .frame(width: 3)
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(mani.lines.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(Theme.maniLine(.body))
                            .foregroundColor(Theme.metin)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(16)
        .background(Theme.kart)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(isAI ? Theme.nazar : Theme.kenar, lineWidth: 1)
        )
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 40, weight: .light))
                .foregroundColor(Theme.altin)
            Text(title)
                .font(.system(.headline, design: .serif))
                .foregroundColor(Theme.metin)
            Text(message)
                .font(.subheadline)
                .foregroundColor(Theme.ikincil)
                .multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(Theme.muhur)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
        .padding(.horizontal, 24)
    }
}
