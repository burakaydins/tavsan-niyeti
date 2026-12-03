import SwiftUI

/// Yazılan maniyi tavşanın zarfıyla gönderme: alıcı ve gönderen adı, zarfın önizlemesi, bağlantı ya da görsel paylaşımı
struct ZarfGonderView: View {
    let mani: Mani
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var favorites = FavoritesManager.shared
    @AppStorage("zarf_kimden") private var kimden = ""
    @State private var kime = ""
    @State private var cekiyor = false
    @State private var acik = false
    @State private var gorsel: UIImage? = nil

    private var metin: String {
        (kime.isEmpty ? "" : "\(kime), ") + "tavşan sana bir zarf çekti. İçinde bir mani var:"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                ScrollView {
                    VStack(spacing: 18) {
                        RabbitFortuneStageView(
                            mani: mani,
                            isPulling: cekiyor,
                            isRevealed: acik,
                            selectedCategory: NiyetCategory(rawValue: mani.category) ?? .ask,
                            onFavoriteToggle: { favorites.toggleFavorite(mani: mani) },
                            isFavorite: favorites.isFavorite(mani: mani),
                            shareText: mani.lines.joined(separator: "\n"),
                            shareImage: gorsel,
                            onReport: {},
                            idleCaption: ("Zarfın hazır", "Adları yaz, sonra gönder")
                        )

                        VStack(spacing: 0) {
                            alan("Kime", text: $kime)
                            Rectangle().fill(Theme.kenar).frame(height: 1)
                            alan("Kimden", text: $kimden)
                        }
                        .atolyeKarti()

                        if let url = ZarfBaglantisi.url(mani: mani, kime: kime, kimden: kimden) {
                            ShareLink(item: url, message: Text(metin)) {
                                Label("Zarfı gönder", systemImage: "paperplane")
                            }
                            .buttonStyle(PrimaryButtonStyle())
                            Text("Arkadaşın bağlantıya dokununca tavşan zarfı onun için çeker. Uygulama gerekmez.")
                                .font(.caption)
                                .foregroundColor(Theme.ikincil)
                                .multilineTextAlignment(.center)
                        }

                        HStack(spacing: 24) {
                            Button { onizle() } label: { Label("Önizle", systemImage: "play") }
                                .disabled(cekiyor)
                            if let gorsel {
                                ShareLink(
                                    item: Image(uiImage: gorsel),
                                    preview: SharePreview("Tavşan Niyeti", image: Image(uiImage: gorsel))
                                ) { Label("Görsel olarak paylaş", systemImage: "photo") }
                            }
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(Theme.vurgu)
                    }
                    .readableContent(maxWidth: 560)
                    .padding(20)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("Zarfla gönder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Kapat") { dismiss() } }
            }
        }
        .tint(Theme.muhur)
        .task(id: kime + "\n" + kimden) {
            // Her harfte değil, yazma durunca çizilir
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard !Task.isCancelled else { return }
            gorsel = kartGorseli()
        }
        .onDisappear { SpeechManager.shared.stop() }
    }

    private func alan(_ ad: String, text: Binding<String>) -> some View {
        HStack {
            Text(ad).foregroundColor(Theme.ikincil).frame(width: 70, alignment: .leading)
            TextField("İsteğe bağlı", text: Binding(
                get: { text.wrappedValue },
                set: { text.wrappedValue = String($0.prefix(30)) }
            ))
            .foregroundColor(Theme.metin)
            .autocorrectionDisabled()
            .accessibilityLabel(ad)
        }
        .frame(minHeight: 44)
    }

    private func onizle() {
        acik = false
        cekiyor = true
        Task {
            try? await Task.sleep(nanoseconds: UInt64(RabbitFortuneStageView.pullDuration * 1_000_000_000))
            cekiyor = false
            acik = true
        }
    }

    private func kartGorseli() -> UIImage? {
        let kart = VStack(spacing: 14) {
            BrandLogo(size: 26)
            if !kime.isEmpty { Text("\(kime) için").font(.system(size: 15, design: .serif)).foregroundColor(Theme.ikincil) }
            OrnamentDivider()
            ForEach(Array(mani.lines.enumerated()), id: \.offset) { _, dize in
                Text(dize).font(.system(size: 19, design: .serif).italic()).foregroundColor(Theme.metin)
            }
            OrnamentDivider()
            if !kimden.isEmpty { Text(kimden).font(.system(size: 15, weight: .semibold, design: .serif)).foregroundColor(Theme.muhur) }
        }
        .padding(24)
        .frame(width: 340)
        .background(Theme.kart)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Theme.kenar, lineWidth: 1.5))
        .padding(12)
        .background(Theme.krem)
        let renderer = ImageRenderer(content: kart)
        renderer.scale = 3
        return renderer.uiImage
    }
}
