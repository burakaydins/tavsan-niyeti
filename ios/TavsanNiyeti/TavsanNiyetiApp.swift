import SwiftUI

@main
struct TavsanNiyetiApp: App {
    @State private var isSplashActive: Bool = true
    
    var body: some Scene {
        WindowGroup {
            ZStack {
                if isSplashActive {
                    SplashScreenView()
                        .transition(.opacity)
                } else {
                    RootTabView()
                        .transition(.opacity)
                }
            }
            .onAppear {
                // 1.6 saniye sonra ana ekrana pürüzsüz geçiş
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        isSplashActive = false
                    }
                }
            }
        }
    }
}
