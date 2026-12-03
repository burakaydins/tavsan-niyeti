import SwiftUI
import StoreKit

/// Özel mani paketlerinin satıldığı sayfa (tek seferlik satın alma, abonelik yok)
struct ManiPaketleriView: View {
    @ObservedObject private var store = PurchaseManager.shared
    @ObservedObject private var quota = QuotaManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var message: String? = nil
    @State private var isRestoring = false

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                ScrollView {
                    VStack(spacing: 18) {
                        header
                        statusCard
                        productsSection
                        if let message {
                            Text(message)
                                .font(.footnote.weight(.semibold))
                                .foregroundColor(Theme.vurgu)
                                .multilineTextAlignment(.center)
                                .transition(.opacity)
                        }
                        footnote
                    }
                    .padding(20)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Kapat") { dismiss() }
                        .foregroundColor(Theme.vurgu)
                }
            }
        }
        .tint(Theme.muhur)
        .task { await store.loadProducts() }
    }

    private var header: some View {
        VStack(spacing: 10) {
            BrandLogo(size: 64, showsTitle: false)
            Text("Özel Mani Paketleri")
                .font(Theme.screenTitle(28))
                .foregroundColor(Theme.metin)
            Text("Günlük \(quota.dailyMaxAIQuota) ücretsiz özel mani hakkın bitince tavşan senin için yeni maniler yazmaya devam etsin.")
                .font(.subheadline)
                .foregroundColor(Theme.ikincil)
                .multilineTextAlignment(.center)
        }
    }

    private var statusCard: some View {
        VStack(spacing: 8) {
            HStack {
                Label("Bugünkü ücretsiz hak", systemImage: "sparkles")
                Spacer()
                Text("\(quota.remainingAIQuota) / \(quota.dailyMaxAIQuota)").fontWeight(.semibold)
            }
            if store.extraCredits > 0 {
                HStack {
                    Label("Ek hakkın", systemImage: "plus.circle")
                    Spacer()
                    Text("\(store.extraCredits)").fontWeight(.semibold)
                }
            }
        }
        .font(.subheadline)
        .foregroundColor(Theme.nazar)
        .padding(14)
        .background(Theme.nazarZemin)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private var productsSection: some View {
        switch store.loadState {
        case .idle, .loading:
            ProgressView("Paketler yükleniyor…")
                .padding(.vertical, 30)
        case .failed:
            VStack(spacing: 10) {
                Text("Paketlere şu an ulaşılamıyor. İnternet bağlantını kontrol edip tekrar dene.")
                    .font(.subheadline)
                    .foregroundColor(Theme.ikincil)
                    .multilineTextAlignment(.center)
                Button("Tekrar dene") { Task { await store.loadProducts() } }
                    .font(.subheadline.weight(.semibold))
            }
            .padding(.vertical, 20)
        case .loaded:
            VStack(spacing: 12) {
                ForEach(store.products, id: \.id) { product in
                    productRow(product)
                }
            }
        }
    }

    private func productRow(_ product: Product) -> some View {
        let credits = ManiPack(rawValue: product.id)?.credits ?? 0
        let isBusy = store.purchasingID == product.id
        return HStack(spacing: 14) {
            ZStack {
                Circle().fill(Theme.nazarZemin)
                Text("\(credits)")
                    .font(.system(.title3, design: .serif).weight(.bold))
                    .foregroundColor(Theme.nazar)
            }
            .frame(width: 52, height: 52)

            VStack(alignment: .leading, spacing: 3) {
                Text(product.displayName)
                    .font(.system(.headline, design: .serif))
                    .foregroundColor(Theme.metin)
                Text(product.description)
                    .font(.caption)
                    .foregroundColor(Theme.ikincil)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Button {
                Task { await buy(product) }
            } label: {
                Group {
                    if isBusy {
                        ProgressView().tint(.white)
                    } else {
                        Text(product.displayPrice).fontWeight(.semibold)
                    }
                }
                .font(.subheadline)
                .foregroundColor(.white)
                .frame(minWidth: 84)
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(LinearGradient(colors: [Theme.muhur, Theme.muhurKoyu], startPoint: .top, endPoint: .bottom))
                .clipShape(Capsule())
            }
            .disabled(store.purchasingID != nil)
            .accessibilityLabel("\(product.displayName), \(product.displayPrice), satın al")
        }
        .padding(14)
        .background(Theme.kart)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.kenar, lineWidth: 1))
    }

    private var footnote: some View {
        VStack(spacing: 8) {
            Text("Tek seferlik satın almadır, abonelik değildir. Ek haklar günlük ücretsiz hakların bitince kullanılır ve süresi dolmaz. iCloud açıksa haklar Apple kimliğine bağlı kalır; uygulamayı yeniden kursan da geri gelir. Ödeme Apple kimliğinden alınır.")
                .font(.caption)
                .foregroundColor(Theme.ikincil)
                .multilineTextAlignment(.center)
            Button {
                Task { await restore() }
            } label: {
                if isRestoring {
                    ProgressView()
                } else {
                    Text("Satın alımları geri yükle")
                }
            }
            .font(.footnote.weight(.semibold))
            .foregroundColor(Theme.vurgu)
            .disabled(isRestoring || store.purchasingID != nil)
            .padding(.vertical, 4)
            HStack(spacing: 16) {
                NavigationLink("Kullanım Koşulları") {
                    LegalTextView(title: "Kullanım Koşulları", text: LegalTexts.terms)
                }
                NavigationLink("Gizlilik") {
                    LegalTextView(title: "Gizlilik Politikası ve KVKK", text: LegalTexts.privacy)
                }
            }
            .font(.caption.weight(.semibold))
            .foregroundColor(Theme.vurgu)
        }
        .padding(.top, 4)
    }

    private func restore() async {
        isRestoring = true
        let outcome = await store.restore()
        isRestoring = false
        withAnimation {
            switch outcome {
            case .restored(let credits):
                message = credits > 0
                    ? "Satın alımların geri yüklendi: \(credits) ek hakkın var."
                    : "Geri yüklenecek hak bulunamadı. Haklar iCloud açıkken aynı Apple kimliğinde saklanır."
            case .cancelled:
                message = nil
            case .failed:
                message = "Geri yükleme tamamlanamadı. İnternet bağlantını kontrol edip tekrar dene."
            }
        }
    }

    private func buy(_ product: Product) async {
        let outcome = await store.purchase(product)
        withAnimation {
            switch outcome {
            case .success:
                let credits = ManiPack(rawValue: product.id)?.credits ?? 0
                message = "Teşekkürler! \(credits) özel mani hakkın eklendi."
            case .pending:
                message = "Satın alma onay bekliyor. Onaylanınca hakların kendiliğinden eklenecek."
            case .failed:
                message = "Satın alma tamamlanamadı. Tekrar deneyebilirsin; sorun sürerse Profil > Destek'ten bize yaz."
            case .cancelled:
                message = nil
            }
        }
    }
}
