import SwiftUI

/// Profil sekmesi (hesapsız sürüm): günlük özel mani hakkı ve ayarlar
struct ProfilView: View {
    @ObservedObject private var quota = QuotaManager.shared
    @ObservedObject private var service = NiyetService.shared
    @ObservedObject private var store = PurchaseManager.shared
    @ObservedObject private var reminders = NotificationManager.shared
    @State private var showPaywall = false
    @Environment(\.openURL) private var openURL

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "Sürüm \(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        ScreenHeader(title: "Profil", subtitle: "Niyetlerin seninle gelsin")

                        brandCard

                        if service.isAIAvailable {
                            quotaCard
                        }

                        reminderCard

                        settingsList

                        Text(appVersion)
                            .font(.caption)
                            .foregroundColor(Theme.ikincil)
                            .frame(maxWidth: .infinity)
                    }
                    .readableContent()
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 24)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $showPaywall) { ManiPaketleriView() }
        .tint(Theme.muhur)
        .task { await reminders.refreshStatus() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            // Kullanıcı Ayarlar'dan izni değiştirip dönmüş olabilir
            Task { await reminders.refreshStatus() }
        }
    }

    /// Günlük hatırlatma: açık/kapalı ve saat
    private var reminderCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: Binding(
                get: { reminders.isEnabled },
                set: { newValue in Task { await reminders.setEnabled(newValue) } }
            )) {
                VStack(alignment: .leading, spacing: 3) {
                    Label("Günlük hatırlatma", systemImage: "bell")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(Theme.metin)
                    Text("Her gün seçtiğin saatte tavşan seni zarf çekmeye çağırır.")
                        .font(.caption)
                        .foregroundColor(Theme.ikincil)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(Theme.muhur)

            if reminders.isEnabled {
                DatePicker(
                    "Saat",
                    selection: Binding(get: { reminders.time }, set: { reminders.setTime($0) }),
                    displayedComponents: .hourAndMinute
                )
                .font(.subheadline)
                .foregroundColor(Theme.metin)
                .environment(\.locale, Locale(identifier: "tr_TR"))
            } else if reminders.isDenied {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Bildirim izni kapalı. Hatırlatma için Ayarlar'dan Tavşan Niyeti bildirimlerini açabilirsin.")
                        .font(.caption)
                        .foregroundColor(Theme.ikincil)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Ayarlar'ı aç") { reminders.openSystemSettings() }
                        .font(.caption.weight(.semibold))
                        .foregroundColor(Theme.muhur)
                }
            }
        }
        .padding(16)
        .background(Theme.kart)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.kenar, lineWidth: 1))
    }

    private var brandCard: some View {
        HStack(spacing: 14) {
            BrandLogo(size: 56, showsTitle: false)
            VStack(alignment: .leading, spacing: 4) {
                Text("Tavşan Niyeti")
                    .font(.system(.title3, design: .serif).weight(.semibold))
                    .foregroundColor(Theme.metin)
                Text("Mani yaz, tavşanın zarfıyla gönder. Manilerin, favorilerin ve geçmişin bu telefonda saklanır.")
                    .font(.footnote)
                    .foregroundColor(Theme.ikincil)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.kart)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Theme.kenar, lineWidth: 1))
    }

    private var quotaCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Bugünkü özel mani hakkın", systemImage: "sparkles")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(quota.remainingAIQuota) / \(quota.dailyMaxAIQuota)")
                    .font(.headline)
            }
            .foregroundColor(Theme.nazar)

            HStack(spacing: 6) {
                ForEach(0..<quota.dailyMaxAIQuota, id: \.self) { i in
                    Capsule()
                        .fill(i < quota.remainingAIQuota ? Theme.nazar : Theme.nazar.opacity(0.18))
                        .frame(height: 5)
                }
            }
            .accessibilityHidden(true)

            Text("Haklar her gece yarısı yenilenir. Özel maniler yapay zekâ ile yazılır; sandıktaki maniler sınırsızdır.")
                .font(.caption)
                .foregroundColor(Theme.nazar.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)

            if store.extraCredits > 0 {
                Text("Satın aldığın ek hak: \(store.extraCredits)")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(Theme.nazar)
            }

            Button {
                showPaywall = true
            } label: {
                Label("Özel mani paketi al", systemImage: "plus.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(Theme.nazar)
                    .clipShape(Capsule())
            }
            .padding(.top, 4)
        }
        .padding(16)
        .background(Theme.nazarZemin)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var settingsList: some View {
        VStack(spacing: 0) {
            NavigationLink {
                LegalTextView(title: "Gizlilik Politikası ve KVKK", text: LegalTexts.privacy)
            } label: {
                SettingsRow(icon: "doc.text", title: "Gizlilik Politikası ve KVKK")
            }
            divider
            NavigationLink {
                LegalTextView(title: "Kullanım Koşulları", text: LegalTexts.terms)
            } label: {
                SettingsRow(icon: "book", title: "Kullanım Koşulları")
            }
            divider
            Button {
                if let url = AppConfig.supportMailURL(subject: "Tavşan Niyeti · Destek", body: "\n\n—\n\(appVersion)") {
                    openURL(url)
                }
            } label: {
                SettingsRow(icon: "bubble.left.and.bubble.right", title: "Destek ve geri bildirim")
            }
            divider
            ShareLink(
                item: AppConfig.appStoreURL,
                message: Text("Tavşan zarfından mani çekmek ister misin? Tavşan Niyeti:")
            ) {
                SettingsRow(icon: "square.and.arrow.up", title: "Uygulamayı paylaş")
            }
        }
        .buttonStyle(.plain)
        .background(Theme.kart)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.kenar, lineWidth: 1))
    }

    private var divider: some View {
        Rectangle().fill(Theme.kenar).frame(height: 1).padding(.leading, 52)
    }
}

private struct SettingsRow: View {
    let icon: String
    let title: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.body)
                .foregroundColor(Theme.vurgu)
                .frame(width: 24)
            Text(title)
                .font(.body)
                .foregroundColor(Theme.metin)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundColor(Theme.ikincil)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .contentShape(Rectangle())
    }
}

struct LegalTextView: View {
    let title: String
    let text: String

    var body: some View {
        ZStack {
            Theme.background
            ScrollView {
                Text(.init(text))
                    .font(.callout)
                    .lineSpacing(4)
                    .foregroundColor(Theme.metin)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}

enum LegalTexts {
    static let privacy = """
    **Kısaca:** Tavşan Niyeti kişisel veri toplamaz. Hesap açılmaz; ad, e-posta, konum ya da rehber istenmez.

    **Telefonda kalanlar**
    Favorilerin, geçmişin (son 50 mani) ve günlük özel mani hakkın yalnızca bu telefonda saklanır. Uygulamayı silince bunlar da silinir. Satın aldığın ek haklar ayrıca, iCloud açıksa kendi iCloud hesabında tutulur; bu bilgi bize gelmez.

    **Özel mani istediğinde**
    "Özel" seçiliyken zarf çekersen sunucumuza yalnızca seçtiğin kategori (ör. "Aşk") gönderilir. Sunucu maniyi yazdırmak için bu kategoriyi yapay zekâ hizmetine (Google Gemini) iletir. Adın, cihaz bilgin ya da başka bir içerik gönderilmez.

    Kötüye kullanımı önlemek için sunucu, günlük istek sınırını uygulamak amacıyla IP adresini en fazla iki gün tutar; sonra kendiliğinden silinir. IP adresi başka bir amaçla kullanılmaz ve kimseyle paylaşılmaz.

    **Paket satın aldığında**
    Ödemeyi Apple alır; kart bilgin bize hiç ulaşmaz. Ek hakkını kullandığında sunucumuza Apple'ın imzaladığı satın alma kaydı gönderilir. Sunucu bu kaydın gerçek olduğunu doğrular ve paketten kaç mani kullanıldığını sayar. Bu kayıtta adın ya da e-postan yoktur.

    **Sandıktaki maniler**
    Sandıktaki maniler uygulamanın içinde gelir; çekmek için internet gerekmez ve hiçbir yere bilgi gönderilmez.

    **Yazdığın maniler ve zarflar**
    Atölyede yazdıkların yalnızca bu telefonda saklanır. Bir zarf gönderdiğinde mani ve yazdığın adlar bağlantının içinde gider; sunucumuza ulaşmaz ve orada saklanmaz. Bağlantıyı alan herkes maniyi okuyabilir.

    **Hatırlatma bildirimi**
    Profil'den açarsan telefonun her gün seçtiğin saatte bir hatırlatma gösterir. Bildirim telefonda hazırlanır; bunun için sunucuya bir şey gönderilmez. İstediğin zaman Profil'den kapatabilirsin.

    **Haklarının**
    6698 sayılı KVKK kapsamındaki soruların ve başvuruların için Profil > Destek ve geri bildirim üzerinden bize yazabilirsin.
    """

    static let terms = """
    **Ne sunuyoruz**
    Tavşan Niyeti, mani yazmayı ve sokaklarda tavşanın zarf çektiği eski geleneği eğlence amacıyla yaşatan bir uygulamadır. Uygulamadaki 1.500 mani, halk manisi ölçüsünde yapay zekâ ile yazıldı; derlenmiş halk şiiri değildir. Çıkan maniler bir öngörü, tavsiye ya da yönlendirme değildir; sağlık, para, hukuk veya ilişki kararlarını manilere dayandırma.

    **Özel maniler**
    "Özel Kısmet" manileri yapay zekâ ile yazılır ve her zaman yerinde olmayabilir. Uygunsuz bulduğun bir maniyi kartın altındaki "Bildir" bağlantısıyla bize iletebilirsin; inceleyip gerekli önlemi alırız. Günlük özel mani hakkı ücretsizdir ve her gece yarısı yenilenir.

    **Özel mani paketleri**
    Paketler tek seferlik satın almadır, abonelik değildir. Ek haklar günlük ücretsiz hakların bitince kullanılır ve süresi dolmaz. Haklar telefonunda ve iCloud açıksa kendi iCloud hesabında saklanır; uygulamayı silip yeniden kurduğunda ya da aynı Apple kimliğiyle başka bir iPhone'da açtığında geri gelir. iCloud kapalıyken uygulamayı silersen kullanılmamış haklar geri gelmez. İade talepleri Apple üzerinden yapılır (reportaproblem.apple.com).

    **Kullanım**
    Uygulamayı kişisel ve yasal amaçlarla kullanabilirsin. Çıkan manileri arkadaşlarınla paylaşabilirsin.

    **Değişiklikler**
    Bu koşullar uygulama güncellendikçe değişebilir; güncel hali her zaman burada yer alır.

    **İletişim**
    Sorun ve önerilerin için Profil > Destek ve geri bildirim.
    """
}
