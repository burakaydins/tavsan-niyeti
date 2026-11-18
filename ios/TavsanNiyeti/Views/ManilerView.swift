import SwiftUI

/// Maniler sekmesi: 15 kategorilik ızgara. Bir kategoriye dokununca Niyet ekranı o kategoriyle açılır.
struct ManilerView: View {
    @EnvironmentObject private var router: AppRouter
    @ObservedObject private var service = NiyetService.shared

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    var body: some View {
        ZStack {
            Theme.background
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ScreenHeader(
                        title: "Maniler",
                        subtitle: "\(NiyetCategory.allCases.count) kategori · \(service.localCount.formatted(.number.locale(Locale(identifier: "tr_TR")))) mani"
                    )
                    if let mani = service.maniOfTheDay {
                        GununManisiCard(mani: mani)
                    }

                    Text("Bir kategori seç, tavşan o sandıktan zarf çeksin.")
                        .font(.subheadline)
                        .foregroundColor(Theme.ikincil)

                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(NiyetCategory.allCases) { cat in
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                router.openNiyet(with: cat)
                            } label: {
                                CategoryCard(category: cat, count: service.localCount(for: cat))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 24)
            }
        }
    }
}

private struct CategoryCard: View {
    let category: NiyetCategory
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                Circle().fill(category.tint.opacity(0.12))
                Image(systemName: category.icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(category.tint)
            }
            .frame(width: 40, height: 40)

            Spacer(minLength: 10)

            Text(category.title)
                .font(.system(.headline, design: .serif))
                .foregroundColor(Theme.metin)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text("\(count) mani")
                .font(.caption)
                .foregroundColor(Theme.ikincil)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 108, alignment: .leading)
        .background(Theme.kart)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.kenar, lineWidth: 1))
        .shadow(color: Theme.vurgu.opacity(0.06), radius: 4, y: 2)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Niyet ekranında bu kategoriyi seçer")
    }
}

/// Maniler sekmesinin başındaki "Günün Manisi" kartı. Her gün değişir; ana ekran widget'ı da aynı maniyi gösterir.
private struct GununManisiCard: View {
    let mani: Mani
    @ObservedObject private var favorites = FavoritesManager.shared

    private var label: (icon: String, title: String) { NiyetCategory.label(for: mani.category) }

    private var shareText: String {
        """
        Tavşan Niyeti · Günün Manisi

        \(mani.lines.joined(separator: "\n"))

        \(AppConfig.appStoreURL)
        """
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 6) {
                Label("Günün Manisi", systemImage: "sun.max")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(Theme.muhur)
                    .lineLimit(1)
                    .fixedSize()
                TagChip(icon: label.icon, title: label.title)
                Spacer(minLength: 4)
                ShareLink(item: shareText) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 16))
                        .foregroundColor(Theme.vurgu)
                        .frame(width: 32, height: 32)
                }
                .accessibilityLabel("Günün manisini paylaş")
                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    favorites.toggleFavorite(mani: mani)
                } label: {
                    Image(systemName: favorites.isFavorite(mani: mani) ? "heart.fill" : "heart")
                        .font(.system(size: 17))
                        .foregroundColor(favorites.isFavorite(mani: mani) ? Theme.muhur : Theme.vurgu)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(favorites.isFavorite(mani: mani) ? "Favorilerden çıkar" : "Favorilere ekle")
            }

            VStack(spacing: 4) {
                ForEach(Array(mani.lines.enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(Theme.maniLine(.body))
                        .foregroundColor(Theme.metin)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
        }
        .padding(16)
        .background(Theme.kart)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.altin.opacity(0.6), lineWidth: 1.2))
    }
}
