import SwiftUI
import StoreKit

public struct ContentView: View {
    @EnvironmentObject private var router: AppRouter
    @StateObject private var service = NiyetService.shared
    @StateObject private var favManager = FavoritesManager.shared
    @StateObject private var quotaManager = QuotaManager.shared
    @ObservedObject private var store = PurchaseManager.shared
    @State private var showPaywall = false
    @Environment(\.openURL) private var openURL
    @Environment(\.requestReview) private var requestReview
    /// Açılan mani sayısı; belirli eşiklerde Apple'ın puanlama penceresi istenir
    @AppStorage("opened_mani_count") private var openedCount = 0
    
    @State private var currentMani: Mani? = nil
    @State private var isPulling: Bool = false
    @State private var isRevealed: Bool = false
    @State private var preferAI: Bool = true
    /// İlk özel maniden önce bir kez: maninin yapay zekâyla yazıldığını ve sunucuya ne gittiğini söyler
    @AppStorage("ai_notice_seen") private var aiNoticeSeen = false
    @State private var showAINotice = false
    /// Paylaşım için kart görseli; her ekran çiziminde değil, mani açıldığında bir kez üretilir
    @State private var shareCardImage: UIImage? = nil
    
    private let appStoreUrl = AppConfig.appStoreURL

    private var selectedCategory: NiyetCategory { router.category }

    public init() {}

    public var body: some View {
        ZStack {
            Theme.background
            
            VStack(spacing: 12) {
                headerView
                
                categoryPickerView
                
                // Ana Fiziksel Tezgâh ve Tavşan Animasyonu.
                // Küçük ekranlarda (iPhone SE) ve büyük yazı boyutlarında açılan kart sığmazsa kaydırılabilir;
                // böylece başlık ve Niyet Çek düğmesi her zaman yerinde kalır.
                GeometryReader { stageGeo in
                ScrollView(.vertical, showsIndicators: false) {
                RabbitFortuneStageView(
                    mani: currentMani,
                    isPulling: isPulling,
                    isRevealed: isRevealed,
                    selectedCategory: NiyetCategory(rawValue: currentMani?.category ?? "") ?? selectedCategory,
                    onFavoriteToggle: {
                        if let mani = currentMani {
                            favManager.toggleFavorite(mani: mani)
                        }
                    },
                    isFavorite: currentMani != nil && favManager.isFavorite(mani: currentMani!),
                    shareText: currentMani.map(shareText(for:)) ?? "",
                    shareImage: shareCardImage,
                    onReport: { if let mani = currentMani { report(mani) } },
                    availableHeight: stageGeo.size.height - 4
                )
                .padding(.bottom, 4)
                }
                }
                .frame(maxHeight: .infinity, alignment: .top)
                
                actionControlsView
            }
            .readableContent(maxWidth: 600)
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .sheet(isPresented: $showPaywall) { ManiPaketleriView() }
        .alert("Özel mani yapay zekâyla yazılır", isPresented: $showAINotice) {
            Button("Anladım, çek") {
                aiNoticeSeen = true
                pullAfterAlertCloses()
            }
            Button("Sandıktan çek") {
                aiNoticeSeen = true
                preferAI = false
                pullAfterAlertCloses()
            }
        } message: {
            Text("Özel Kısmet manilerini sunucumuz üzerinden Google Gemini yazar. Yalnızca seçtiğin konu (ör. \"Aşk\") gönderilir; adın, yazdıkların ya da cihaz bilgin gönderilmez. Sandıktaki maniler internetsiz çalışır.")
        }
        .onChange(of: router.category) { _ in
            // Maniler ızgarasından ya da şeritten yeni kategori seçilince açık kart kapanır
            guard !isPulling, isRevealed else { return }
            withAnimation(.easeInOut(duration: 0.25)) {
                isRevealed = false
                currentMani = nil
            }
            shareCardImage = nil
        }
    }
    
    // MARK: - Başlık: logo + özel mani hakkı
    private var headerView: some View {
        // Logo solda, hak rozeti sağda: dar ekranlarda ve büyük yazıda üst üste binmez
        HStack(spacing: 8) {
            BrandLogo(size: 30)
                .layoutPriority(1)
            Spacer(minLength: 4)
            // Özel mani yalnızca sunucu (veya geliştirme anahtarı) tanımlıysa sunulur
            if service.isAIAvailable {
                aiStatusToggle
                    .fixedSize()
            }
        }
        .frame(minHeight: 40)
    }
    
    // MARK: - Özel / Geleneksel seçimi ve kalan hak
    private var aiStatusToggle: some View {
        let quota = quotaManager.remainingAIQuota
        let extra = store.extraCredits
        let on = preferAI && (quota > 0 || extra > 0)
        let label: String = {
            guard preferAI else { return "Sandıktan" }
            if quota > 0 { return "\(quota)/\(quotaManager.dailyMaxAIQuota)" }
            if extra > 0 { return "+\(extra)" }
            return "Hak bitti"
        }()
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            preferAI.toggle()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: on ? "sparkles" : "leaf")
                    .font(.caption.weight(.semibold))
                Text(label)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(on ? Theme.nazarZemin : Theme.etiketZemin)
            .foregroundColor(on ? Theme.nazar : Theme.vurgu)
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder((on ? Theme.nazar : Theme.vurgu).opacity(0.35), lineWidth: 1))
        }
        .accessibilityLabel(preferAI ? "Özel mani açık, bugün \(quota) ücretsiz ve \(extra) ek hak kaldı" : "Sandıktaki maniler seçili")
        .accessibilityHint("Özel mani ve sandıktaki maniler arasında geçiş yapar")
    }
    
    // MARK: - Kategori Seçici
    private var categoryPickerView: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(NiyetCategory.allCases) { cat in
                        let isSelected = selectedCategory == cat
                        Button {
                            guard !isPulling else { return }
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                router.category = cat
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: cat.icon)
                                    .font(.caption.weight(.semibold))
                                Text(cat.title)
                                    .font(.subheadline.weight(.semibold))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(isSelected ? Theme.vurgu : Color.white)
                            .foregroundColor(isSelected ? .white : Theme.metin)
                            .clipShape(Capsule())
                            .overlay(Capsule().strokeBorder(isSelected ? Color.clear : Theme.kenar, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .id(cat)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
                .padding(.vertical, 2)
            }
            .onAppear { proxy.scrollTo(selectedCategory, anchor: .center) }
            .onChange(of: router.category) { cat in
                // Seçili kategori her zaman görünür kalsın
                withAnimation { proxy.scrollTo(cat, anchor: .center) }
            }
        }
    }
    
    // MARK: - Aksiyon Butonu
    private var actionControlsView: some View {
        VStack(spacing: 10) {
            Button {
                if service.isAIAvailable && preferAI && !aiNoticeSeen && !AppRouter.isUITest {
                    showAINotice = true
                } else {
                    pullNiyetWithRealAnimation()
                }
            } label: {
                HStack(spacing: 8) {
                    if isPulling {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "sparkles")
                    }
                    Text(isPulling ? "Tavşan zarf çekiyor…" : (!isRevealed ? "Niyet Çek" : "Başka Bir Zarf Çek"))
                        .fontWeight(.semibold)
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(isPulling)
            
            if isRevealed, let notice = service.lastNotice {
                aiNotice(notice)
            } else if service.isAIAvailable && preferAI {
                quotaHint
            }
        }
    }

    /// Özel mani istendi ama alınamadı: nedenini ve hakkın düşmediğini söyler
    @ViewBuilder
    private func aiNotice(_ notice: NiyetService.AINotice) -> some View {
        if notice == .noCredits {
            noCreditsNotice
        } else {
            connectionNotice(notice)
        }
    }

    /// Hak bitince: bu kartın geleneksel mani olduğunu, hakların ne zaman yenileneceğini ve paket seçeneğini söyler
    private var noCreditsNotice: some View {
        VStack(spacing: 4) {
            Text("Bugünkü özel manilerin bitti; bu mani sandıktan.")
                .foregroundColor(Theme.vurgu)
            HStack(spacing: 4) {
                Text("Haklar gece yarısı yenilenir ·").foregroundColor(Theme.ikincil)
                Button("Paket al") { showPaywall = true }
                    .fontWeight(.semibold)
                    .foregroundColor(Theme.nazar)
                    .disabled(isPulling)
            }
        }
        .font(.caption)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func connectionNotice(_ notice: NiyetService.AINotice) -> some View {
        let text: String
        let icon: String
        switch notice {
        case .offline:
            icon = "wifi.slash"
            text = "İnternet bağlantısı yok; sandıktan mani çıktı. Özel hakkın düşmedi."
        case .unavailable, .noCredits:
            icon = "exclamationmark.circle"
            text = "Özel mani şu an yazılamadı; sandıktan mani çıktı. Hakkın düşmedi."
        }
        return Label(text, systemImage: icon)
            .font(.caption)
            .foregroundColor(Theme.vurgu)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
    }

    /// Butonun altındaki hak bilgisi; ücretsiz ve ek hak bittiyse paket sayfasına götürür
    @ViewBuilder
    private var quotaHint: some View {
        if quotaManager.remainingAIQuota > 0 {
            if !isRevealed {
                Text("Günde \(quotaManager.dailyMaxAIQuota) özel mani hakkın var · sandıktakiler sınırsız")
                    .font(.caption)
                    .foregroundColor(Theme.ikincil)
                    .multilineTextAlignment(.center)
            }
        } else if store.extraCredits > 0 {
            Text("Bugünkü ücretsiz hakların bitti · \(store.extraCredits) ek hakkın var")
                .font(.caption)
                .foregroundColor(Theme.ikincil)
        } else {
            Button {
                showPaywall = true
            } label: {
                HStack(spacing: 4) {
                    Text("Bugünkü özel hakların bitti.").foregroundColor(Theme.ikincil)
                    Text("Paket al").fontWeight(.semibold).foregroundColor(Theme.nazar)
                }
                .font(.caption)
            }
            .disabled(isPulling)
        }
    }

    private func shareText(for mani: Mani) -> String {
        """
        Tavşan Niyeti:

        \(mani.lines.joined(separator: "\n"))

        Sen de niyetini çek: \(appStoreUrl)
        """
    }

    /// "Uygunsuz mu? Bildir": maniyi destek adresine e-postayla gönderir
    private func report(_ mani: Mani) {
        let body = """
        Bu yapay zekâ manisini uygunsuz buldum:

        \(mani.lines.joined(separator: "\n"))

        Kategori: \(NiyetCategory.label(for: mani.category).title)
        """
        if let url = AppConfig.supportMailURL(subject: "Tavşan Niyeti · Uygunsuz mani bildirimi", body: body) {
            openURL(url)
        }
    }
    
    /// Uyarı penceresi kapanırken başlayan çekme animasyonu görünmüyor; kapanış bitince başlatılır
    private func pullAfterAlertCloses() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            pullNiyetWithRealAnimation()
        }
    }

    // MARK: - Gerçek Niyet Çekme Animasyonu
    private func pullNiyetWithRealAnimation() {
        // Eğer kart zaten açıksa önce kapat
        if isRevealed {
            withAnimation(.easeInOut(duration: 0.25)) {
                isRevealed = false
                currentMani = nil
            }
            shareCardImage = nil
        }
        
        // Tavşan çekmeye başlar
        isPulling = true
        
        Task {
            // Paralelde niyet çekilir
            let niyet = await service.fetchNiyet(category: selectedCategory, preferAI: preferAI)
            
            // Tavşanın zarfı çekme, sunma ve açma animasyonu bitene kadar bekle
            try? await Task.sleep(nanoseconds: UInt64(RabbitFortuneStageView.pullDuration * 1_000_000_000))
            
            await MainActor.run {
                self.currentMani = niyet
                self.shareCardImage = self.renderCardImage(mani: niyet)
                self.isPulling = false
                self.isRevealed = true
                self.favManager.addToHistory(mani: niyet)
                ReadingTracker.shared.markRead(niyet)
                self.askForReviewIfNeeded()
            }
        }
    }
    
    /// 5., 25. ve 75. manide puanlama penceresi istenir. Gösterip göstermemeye Apple karar verir
    /// (yılda en fazla 3 kez); kullanıcı maniyi okuyabilsin diye birkaç saniye beklenir.
    private func askForReviewIfNeeded() {
        openedCount += 1
        guard [5, 25, 75].contains(openedCount), !AppRouter.isUITest else { return }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            requestReview()
        }
    }

    // MARK: - ImageRenderer ile Kart Görseli Üretme
    @MainActor
    private func renderCardImage(mani: Mani) -> UIImage? {
        let label = NiyetCategory.label(for: mani.category)
        let isAI = mani.source == "ai"
        let cardToRender = VStack(spacing: 14) {
            HStack {
                BrandLogo(size: 26)
                Spacer()
                TagChip(icon: label.icon, title: label.title)
            }
            OrnamentDivider()
            VStack(spacing: 6) {
                ForEach(Array(mani.lines.enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(.system(size: 19, design: .serif).italic())
                        .foregroundColor(Theme.metin)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.vertical, 6)
            OrnamentDivider()
            HStack(alignment: .center) {
                Text(isAI ? "Özel Kısmet · yapay zekâ ile yazıldı" : "Kısmetine inat etme, sabret!")
                    .font(.system(size: 11, design: .serif).italic())
                    .foregroundColor(Theme.ikincil)
                Spacer()
                if let qr = QRCodeGenerator.generate(from: appStoreUrl) {
                    Image(uiImage: qr)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 38, height: 38)
                }
            }
        }
        .padding(20)
        .frame(width: 340)
        .background(Theme.kart)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(isAI ? Theme.nazar : Theme.kenar, lineWidth: 1.5)
        )
        .padding(12)
        .background(Theme.krem)
        
        let renderer = ImageRenderer(content: cardToRender)
        renderer.scale = 3.0
        return renderer.uiImage
    }
}
