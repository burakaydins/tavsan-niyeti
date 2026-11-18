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
}

/// Alt gezinme çubuğu: Niyet · Maniler · Favoriler · Geçmiş · Profil
struct RootTabView: View {
    @StateObject private var router = AppRouter()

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
    }
}
