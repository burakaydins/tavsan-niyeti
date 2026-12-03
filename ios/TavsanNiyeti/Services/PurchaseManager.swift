import Foundation
import StoreKit

/// Satılan özel mani paketleri (App Store Connect'te "Tüketilebilir" ürün olarak açılmalı).
/// Kimlikler sunucudaki `backend/api/niyet.js > PACKS` ile aynı tutulmalı.
public enum ManiPack: String, CaseIterable {
    case mani10 = "com.burak.tavsanniyeti.mani10"
    case mani30 = "com.burak.tavsanniyeti.mani30"

    public var credits: Int {
        switch self {
        case .mani10: return 10
        case .mani30: return 30
        }
    }
}

/// Satın alınmış bir paketin kaydı. `jws`, sunucunun paketi doğrulaması için Apple'ın imzaladığı işlem bilgisidir.
struct PurchasedPack: Codable, Equatable {
    let transactionID: UInt64
    let productID: String
    let jws: String
    let total: Int
    var used: Int

    var remaining: Int { max(0, total - used) }
}

/// StoreKit 2 ile paket satışı ve ek özel mani hakları.
/// Ek haklar günlük ücretsiz hak bittiğinde kullanılır. Telefonda ve kullanıcının kendi iCloud'unda
/// (anahtar-değer deposu) saklanır; uygulama silinip yeniden kurulsa ya da telefon değişse de geri gelir.
/// Hesap gerekmez; iCloud kapalıysa yalnızca telefonda kalır. Kullanım sayısını asıl sunucu tutar.
@MainActor
public final class PurchaseManager: ObservableObject {
    public static let shared = PurchaseManager()

    public enum LoadState: Equatable { case idle, loading, loaded, failed }

    @Published public private(set) var products: [Product] = []
    @Published public private(set) var loadState: LoadState = .idle
    @Published public private(set) var purchasingID: String? = nil
    @Published private(set) var packs: [PurchasedPack] = []

    /// Kalan ek özel mani hakkı (satın alınan paketlerden)
    public var extraCredits: Int { packs.reduce(0) { $0 + $1.remaining } }

    private let storageKey = "purchased_mani_packs"
    private var updatesTask: Task<Void, Never>? = nil
    private let cloud = NSUbiquitousKeyValueStore.default

    private init() {
        load()
        // Başka bir cihazda (ya da yeniden kurulumdan önce) kaydedilen paketler iCloud'dan gelir
        NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloud,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.mergeFromCloud() }
        }
        cloud.synchronize()
        mergeFromCloud()
        // Uygulama kapalıyken tamamlanan ya da onay bekleyen (Satın Alma İzni) işlemleri yakala
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                await self?.handle(result)
            }
        }
        Task { await handleUnfinished() }
    }

    // MARK: - Ürünler

    public func loadProducts() async {
        guard loadState != .loading else { return }
        loadState = .loading
        do {
            let fetched = try await Product.products(for: ManiPack.allCases.map(\.rawValue))
            products = fetched.sorted { $0.price < $1.price }
            loadState = products.isEmpty ? .failed : .loaded
        } catch {
            loadState = .failed
        }
    }

    // MARK: - Satın alma

    public enum PurchaseOutcome { case success, cancelled, pending, failed }

    public func purchase(_ product: Product) async -> PurchaseOutcome {
        purchasingID = product.id
        defer { purchasingID = nil }
        do {
            switch try await product.purchase() {
            case .success(let result):
                return await handle(result) ? .success : .failed
            case .userCancelled:
                return .cancelled
            case .pending:
                return .pending
            @unknown default:
                return .failed
            }
        } catch {
            return .failed
        }
    }

    /// Doğrulanmış bir işlemi paket olarak kaydeder ve kapatır. Aynı işlem iki kez sayılmaz.
    @discardableResult
    private func handle(_ result: VerificationResult<Transaction>) async -> Bool {
        guard case .verified(let transaction) = result,
              let pack = ManiPack(rawValue: transaction.productID) else {
            return false
        }
        if transaction.revocationDate == nil,
           !packs.contains(where: { $0.transactionID == transaction.id }) {
            packs.append(PurchasedPack(
                transactionID: transaction.id,
                productID: transaction.productID,
                jws: result.jwsRepresentation,
                total: pack.credits * max(1, transaction.purchasedQuantity),
                used: 0
            ))
            save()
        }
        await transaction.finish()
        return true
    }

    public enum RestoreOutcome { case restored(credits: Int), cancelled, failed }

    /// "Satın alımları geri yükle": App Store ile eşitler, yarım kalan işlemleri işler ve
    /// iCloud'daki paketleri yeniden okur.
    public func restore() async -> RestoreOutcome {
        var outcome: RestoreOutcome? = nil
        do {
            try await AppStore.sync()
        } catch StoreKitError.userCancelled {
            outcome = .cancelled
        } catch {
            outcome = .failed
        }
        await handleUnfinished()
        cloud.synchronize()
        mergeFromCloud()
        return outcome ?? .restored(credits: extraCredits)
    }

    private func handleUnfinished() async {
        for await result in Transaction.unfinished {
            await handle(result)
        }
    }

    // MARK: - Ek hak kullanımı

    /// Sunucuya gönderilecek paket (hakkı kalan ilk paket)
    func nextPackForRequest() -> PurchasedPack? {
        packs.first { $0.remaining > 0 }
    }

    /// Özel mani başarıyla geldiğinde bir hak düşülür
    func consumeCredit(from transactionID: UInt64) {
        guard let i = packs.firstIndex(where: { $0.transactionID == transactionID }) else { return }
        packs[i].used = min(packs[i].total, packs[i].used + 1)
        save()
    }

    /// Sunucu paketin bittiğini söylerse (ör. uygulama yeniden kurulup sayaç sıfırlandıysa) paket kapatılır
    func markExhausted(_ transactionID: UInt64) {
        guard let i = packs.firstIndex(where: { $0.transactionID == transactionID }) else { return }
        packs[i].used = packs[i].total
        save()
    }

    // MARK: - Saklama

    private func load() {
        packs = decode(UserDefaults.standard.data(forKey: storageKey))
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(packs) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
        cloud.set(data, forKey: storageKey)
        cloud.synchronize()
    }

    private func decode(_ data: Data?) -> [PurchasedPack] {
        guard let data, let decoded = try? JSONDecoder().decode([PurchasedPack].self, from: data) else { return [] }
        return decoded
    }

    /// iCloud'daki kayıtları telefondakilerle birleştirir. Aynı işlem iki yerde varsa
    /// kullanılan hak sayısının büyüğü alınır (kullanım hiç geri gitmez).
    private func mergeFromCloud() {
        let remote = decode(cloud.data(forKey: storageKey))
        guard !remote.isEmpty else {
            if !packs.isEmpty { save() } // ilk kez: telefondakileri iCloud'a da yaz
            return
        }
        var merged = packs
        for pack in remote {
            if let i = merged.firstIndex(where: { $0.transactionID == pack.transactionID }) {
                merged[i].used = max(merged[i].used, pack.used)
            } else {
                merged.append(pack)
            }
        }
        if merged != packs || merged != remote {
            packs = merged
            save()
        }
    }
}
