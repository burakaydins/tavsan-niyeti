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
