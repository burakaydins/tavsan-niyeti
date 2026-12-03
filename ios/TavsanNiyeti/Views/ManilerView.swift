import SwiftUI

/// Maniler sekmesi: mani kütüphanesi. Günün manisi, bütün manilerde arama ve 15 kategori.
/// Bir kategoriye dokununca o kategorinin bütün manileri listelenir; oradan zarf da çekilebilir.
struct ManilerView: View {
    @ObservedObject private var service = NiyetService.shared
    @ObservedObject private var reading = ReadingTracker.shared
    @State private var query = ""
    @State private var selected: Mani? = nil
    @State private var path: [NiyetCategory] = []

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    private var results: [Mani] { service.searchLocal(query) }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                Theme.background
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ScreenHeader(
                            title: "Maniler",
                            subtitle: "\(NiyetCategory.allCases.count) kategori · \(service.localCount.formatted(.number.locale(Locale(identifier: "tr_TR")))) mani · \(reading.readIDs.count) okundu"
                        )

                        SearchField(text: $query)

                        if query.trimmingCharacters(in: .whitespaces).isEmpty {
                            if let mani = service.maniOfTheDay {
                                GununManisiCard(mani: mani)
                            }

                            Text("Bir kategori seç, bütün manilerini oku ya da tavşana zarf çektir.")
                                .font(.subheadline)
                                .foregroundColor(Theme.ikincil)

                            LazyVGrid(columns: columns, spacing: 12) {
                                ForEach(NiyetCategory.allCases) { cat in
                                    Button {
                                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                        path.append(cat)
                                    } label: {
                                        CategoryCard(
                                            category: cat,
                                            count: service.localCount(for: cat),
                                            read: reading.readCount(in: cat)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.top, 4)

                            Text("1.500 mani, halk manisi ölçüsünde yapay zekâ ile yazıldı.")
                                .font(.caption)
                                .foregroundColor(Theme.ikincil)
                        } else {
                            searchResults
                        }
                    }
                    .readableContent()
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 24)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: NiyetCategory.self) { cat in
                KategoriManileriView(category: cat)
            }
        }
        .sheet(item: $selected) { mani in
            ManiDetailView(mani: mani)
        }
    }

    @ViewBuilder
    private var searchResults: some View {
        let found = results
        if found.isEmpty {
            EmptyStateView(
                icon: "magnifyingglass",
                title: "Mani bulunamadı",
                message: "Başka bir kelime dene: gül, yar, sabır, gurbet…",
                actionTitle: nil
            ) {}
        } else {
            Text(found.count >= 60 ? "İlk 60 sonuç" : "\(found.count) mani bulundu")
                .font(.subheadline)
                .foregroundColor(Theme.ikincil)
            LazyVStack(spacing: 12) {
                ForEach(found) { mani in
                    ManiListCard(mani: mani, trailingText: "")
                        .contentShape(Rectangle())
                        .onTapGesture { selected = mani }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityHint("Maniyi açar")
                }
            }
        }
    }
}

/// Kütüphanedeki arama kutusu
private struct SearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(Theme.ikincil)
            TextField("Manilerde ara: gül, yar, sabır…", text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .foregroundColor(Theme.metin)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(Theme.ikincil)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Aramayı temizle")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(Theme.kart)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.kenar, lineWidth: 1))
    }
}

/// Bir kategorinin bütün manileri: okunma ilerlemesi, zarf çekme düğmesi ve liste
struct KategoriManileriView: View {
    let category: NiyetCategory
    @EnvironmentObject private var router: AppRouter
    @ObservedObject private var reading = ReadingTracker.shared
    @State private var selected: Mani? = nil
    @State private var onlyUnread = false

    private var all: [Mani] { NiyetService.shared.localManiler(for: category) }

    var body: some View {
        let list = onlyUnread ? all.filter { !reading.isRead($0) } : all
        let readCount = reading.readCount(in: category)

        ZStack {
            Theme.background
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().fill(category.tint.opacity(0.12))
                            Image(systemName: category.icon)
                                .font(.system(size: 20, weight: .medium))
                                .foregroundColor(category.tint)
                        }
                        .frame(width: 52, height: 52)
                        ScreenHeader(title: category.title, subtitle: "\(all.count) mani")
                    }

                    progressCard(read: readCount, total: all.count)

                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        router.openNiyet(with: category)
                    } label: {
                        Label("Bu sandıktan zarf çek", systemImage: "envelope")
                    }
                    .buttonStyle(PrimaryButtonStyle())

                    Picker("Gösterilen", selection: $onlyUnread) {
                        Text("Tümü").tag(false)
                        Text("Okunmamışlar").tag(true)
                    }
                    .pickerStyle(.segmented)

                    if list.isEmpty {
                        EmptyStateView(
                            icon: "checkmark.seal",
                            title: "Hepsini okudun",
                            message: "\(category.title) sandığındaki bütün manileri okudun.",
                            actionTitle: nil
                        ) {}
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(list) { mani in
                                ManiListCard(mani: mani, trailingText: reading.isRead(mani) ? "Okundu" : "")
                                    .opacity(reading.isRead(mani) ? 0.85 : 1)
                                    .contentShape(Rectangle())
                                    .onTapGesture { selected = mani }
                                    .accessibilityAddTraits(.isButton)
                                    .accessibilityHint("Maniyi açar")
                            }
                        }
                    }
                }
                .readableContent()
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .tint(Theme.vurgu)
        .sheet(item: $selected) { mani in
            ManiDetailView(mani: mani)
        }
    }

    private func progressCard(read: Int, total: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Okunan maniler")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(Theme.metin)
                Spacer()
                Text("\(read) / \(total)")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundColor(Theme.vurgu)
            }
            ProgressView(value: Double(read), total: Double(max(total, 1)))
                .tint(Theme.altin)
            Text(read == total && total > 0
                 ? "Bu sandıkta okumadığın mani kalmadı."
                 : "Zarftan çıkan ve burada açtığın maniler okundu sayılır.")
                .font(.caption)
                .foregroundColor(Theme.ikincil)
        }
        .padding(14)
        .background(Theme.kart)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.kenar, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

/// Kütüphanede bir maniye dokununca açılan büyük kart: sesli oku, paylaş, favori
struct ManiDetailView: View {
    let mani: Mani
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var favorites = FavoritesManager.shared

    private var label: (icon: String, title: String) { NiyetCategory.label(for: mani.category) }

    private var shareText: String {
        """
        Tavşan Niyeti · \(label.title) manisi

        \(mani.lines.joined(separator: "\n"))

        \(AppConfig.appStoreURL)
        """
    }

    var body: some View {
        ZStack {
            Theme.background
            VStack(spacing: 20) {
                HStack {
                    TagChip(icon: label.icon, title: label.title)
                    Spacer()
                    Button("Kapat") { dismiss() }
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(Theme.vurgu)
                }

                Spacer(minLength: 0)

                VStack(spacing: 16) {
                    OrnamentDivider()
                    VStack(spacing: 8) {
                        ForEach(Array(mani.lines.enumerated()), id: \.offset) { _, line in
                            Text(line)
                                .font(Theme.maniLine(.title2))
                                .foregroundColor(Theme.metin)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.6)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    OrnamentDivider()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 24)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Theme.kart)
                        .shadow(color: Theme.vurgu.opacity(0.15), radius: 12, y: 6)
                )
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Theme.kenar, lineWidth: 1))

                HStack(spacing: 28) {
                    actionButton(title: "Sesli oku") {
                        SpeakButton(mani: mani, size: 22, frame: 52)
                    }

                    actionButton(title: "Paylaş") {
                        ShareLink(item: shareText) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 22))
                                .foregroundColor(Theme.vurgu)
                                .frame(width: 52, height: 52)
                        }
                        .accessibilityLabel("Maniyi paylaş")
                    }

                    actionButton(title: "Favori") {
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            favorites.toggleFavorite(mani: mani)
                        } label: {
                            Image(systemName: favorites.isFavorite(mani: mani) ? "heart.fill" : "heart")
                                .font(.system(size: 22))
                                .foregroundColor(favorites.isFavorite(mani: mani) ? Theme.muhur : Theme.vurgu)
                                .frame(width: 52, height: 52)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(favorites.isFavorite(mani: mani) ? "Favorilerden çıkar" : "Favorilere ekle")
                    }
                }

                Spacer(minLength: 0)
            }
            .readableContent(maxWidth: 560)
            .padding(24)
        }
        .presentationDetents([.large])
        .onAppear { ReadingTracker.shared.markRead(mani) }
        .onDisappear { SpeechManager.shared.stop() }
    }

    private func actionButton<Content: View>(title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 4) {
            content()
                .background(Circle().fill(Theme.kart))
                .overlay(Circle().strokeBorder(Theme.kenar, lineWidth: 1))
            Text(title)
                .font(.caption)
                .foregroundColor(Theme.ikincil)
        }
    }
}

private struct CategoryCard: View {
    let category: NiyetCategory
    let count: Int
    var read: Int = 0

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
            Text(read > 0 ? "\(read)/\(count) okundu" : "\(count) mani")
                .font(.caption)
                .foregroundColor(Theme.ikincil)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 108, alignment: .leading)
        .background(Theme.kart)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.kenar, lineWidth: 1))
        .shadow(color: Theme.vurgu.opacity(0.06), radius: 4, y: 2)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Bu kategorinin manilerini açar")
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
                SpeakButton(mani: mani, size: 16, frame: 32)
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
