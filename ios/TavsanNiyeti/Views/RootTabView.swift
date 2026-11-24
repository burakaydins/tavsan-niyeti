import SwiftUI

/// Sekmeler arası ortak durum: hangi sekme açık, Niyet ekranında hangi kategori seçili
@MainActor
final class AppRouter: ObservableObject {
    enum Tab: Hashable { case niyet, maniler, favoriler, gecmis, profil }

    @Published var tab: Tab = .niyet
    @Published var category: NiyetCategory = .ask

    /// Maniler ızgarasından bir kategoriye dokununca Niyet ekranına o kategoriyle dönülür
    func openNiyet(with category: NiyetCategory) {
        self.category = category
        tab = .niyet
    }

    /// UI testlerinde tanıtım ekranı ve puanlama isteği atlanır
    static let isUITest = ProcessInfo.processInfo.arguments.contains("-UITestMode")
}

/// Alt gezinme çubuğu: Niyet · Maniler · Favoriler · Geçmiş · Profil
struct RootTabView: View {
    @StateObject private var router = AppRouter()
    @AppStorage("onboarding_seen_v1") private var onboardingSeen = false

    var body: some View {
        TabView(selection: $router.tab) {
            ContentView()
                .tabItem { Label("Niyet", systemImage: "envelope") }
                .tag(AppRouter.Tab.niyet)

            ManilerView()
                .tabItem { Label("Maniler", systemImage: "book") }
                .tag(AppRouter.Tab.maniler)

            FavorilerView()
                .tabItem { Label("Favoriler", systemImage: "heart") }
                .tag(AppRouter.Tab.favoriler)

            GecmisView()
                .tabItem { Label("Geçmiş", systemImage: "clock") }
                .tag(AppRouter.Tab.gecmis)

            ProfilView()
                .tabItem { Label("Profil", systemImage: "person") }
                .tag(AppRouter.Tab.profil)
        }
        .tint(Theme.muhur)
        .environmentObject(router)
        // Yazılar sistem yazı boyutuna uyar; düzen taşmasın diye üst sınır konur
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        // İlk açılışta bir kez: uygulamanın nasıl kullanıldığı
        .sheet(isPresented: Binding(
            get: { !onboardingSeen && !AppRouter.isUITest },
            set: { if !$0 { onboardingSeen = true } }
        )) {
            OnboardingView { onboardingSeen = true }
                .interactiveDismissDisabled()
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
    }
}

/// İlk açılış tanıtımı: üç kısa madde ve Başla düğmesi
struct OnboardingView: View {
    let onStart: () -> Void

    var body: some View {
        ZStack {
            Theme.background
            ScrollView {
                VStack(spacing: 22) {
                    BrandLogo(size: 64, showsTitle: false)
                        .padding(.top, 28)
                    VStack(spacing: 6) {
                        Text("Hoş geldin")
                            .font(Theme.screenTitle(30))
                            .foregroundColor(Theme.metin)
                        Text("Sokakların eski geleneği cebinde: tavşan zarf çeker, zarftan sana bir mani çıkar.")
                            .font(.subheadline)
                            .foregroundColor(Theme.ikincil)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        OnboardingRow(
                            icon: "envelope", tint: Theme.muhur,
                            title: "Niyet tut, zarfı çek",
                            text: "Bir kategori seç ve Niyet Çek'e dokun. Tavşan sandıktan senin zarfını çeker."
                        )
                        OnboardingRow(
                            icon: "sparkles", tint: Theme.nazar,
                            title: "Özel Kısmet",
                            text: "Sağ üstteki rozet açıkken tavşan sana yepyeni bir mani yazar. Her gün 3 tane ücretsiz."
                        )
                        OnboardingRow(
                            icon: "leaf", tint: Theme.vurgu,
                            title: "Geleneksel maniler",
                            text: "Rozete dokunarak geleneksele geç: 1.500 halk manisi, internetsiz ve sınırsız."
                        )
                        OnboardingRow(
                            icon: "books.vertical", tint: Theme.altin,
                            title: "Mani kütüphanesi",
                            text: "Maniler sekmesinde 1.500 maniyi oku, kelimeyle ara, sesli dinle. Her gün yeni bir Günün Manisi; widget olarak ana ekranda da."
                        )
                    }
                    .padding(18)
                    .background(Theme.kart)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Theme.kenar, lineWidth: 1))

                    Button {
                        onStart()
                    } label: {
                        Label("Başla", systemImage: "sparkles")
                    }
                    .buttonStyle(PrimaryButtonStyle())

                    Text("Maniler eğlence içindir; bir öngörü ya da tavsiye değildir.")
                        .font(.caption)
                        .foregroundColor(Theme.ikincil)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 24)
            }
        }
    }
}

private struct OnboardingRow: View {
    let icon: String
    let tint: Color
    let title: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle().fill(tint.opacity(0.12))
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(tint)
            }
            .frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(.headline, design: .serif))
                    .foregroundColor(Theme.metin)
                Text(text)
                    .font(.subheadline)
                    .foregroundColor(Theme.ikincil)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
