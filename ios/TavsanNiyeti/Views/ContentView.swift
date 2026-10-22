import SwiftUI
import AudioToolbox

public struct ContentView: View {
    @StateObject private var service = NiyetService.shared
    @StateObject private var favManager = FavoritesManager.shared
    
    @State private var selectedCategory: NiyetCategory = .genel
    @State private var currentMani: Mani? = nil
    @State private var isLoading: Bool = false
    @State private var preferAI: Bool = true
    @State private var showNotebook: Bool = false
    
    // Animasyon durumları
    @State private var isFlipped: Bool = false
    @State private var cardOffset: CGFloat = 100
    @State private var cardOpacity: Double = 0.0
    @State private var rabbitBounce: CGFloat = 0.0
    @State private var sealScale: CGFloat = 0.0
    
    private let appStoreUrl = "https://apps.apple.com/app/tavsan-niyeti"

    public init() {}

    public var body: some View {
        NavigationStack {
            ZStack {
                parchmentBackground
                
                VStack(spacing: 16) {
                    headerView
                    
                    categoryPickerView
                    
                    Spacer()
                    
                    // Ana Etkileşim Alanı
                    ZStack {
                        if isLoading {
                            rabbitPickingView
                                .transition(.scale.combined(with: .opacity))
                        } else if let mani = currentMani {
                            revealedFortuneCard(mani: mani)
                                .offset(y: cardOffset)
                                .opacity(cardOpacity)
                                .rotation3DEffect(
                                    .degrees(isFlipped ? 0 : 90),
                                    axis: (x: 0.0, y: 1.0, z: 0.0)
                                )
                        } else {
                            initialRabbitBoxView
                                .transition(.opacity)
                        }
                    }
                    .frame(height: 380)
                    
                    Spacer()
                    
                    actionControlsView
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    notebookButton
                }
                ToolbarItem(placement: .topBarTrailing) {
                    aiStatusToggle
                }
            }
            .sheet(isPresented: $showNotebook) {
                NiyetDefteriView()
            }
        }
    }
    
    // MARK: - Arka Plan
    private var parchmentBackground: some View {
        LinearGradient(
            colors: [
                Color(red: 0.98, green: 0.96, blue: 0.92),
                Color(red: 0.94, green: 0.90, blue: 0.83),
                Color(red: 0.91, green: 0.87, blue: 0.79)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
    
    // MARK: - Başlık
    private var headerView: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                Text("📜")
                Text("TAVŞAN NİYETİ")
                    .font(.system(.title2, design: .serif, weight: .bold))
                    .tracking(2)
                    .foregroundColor(Color(red: 0.35, green: 0.22, blue: 0.15))
                Text("🐇")
            }
            
            Text("Kısmetini seç, tavşan zarfını çeksin")
                .font(.system(.subheadline, design: .serif))
                .foregroundColor(Color(red: 0.50, green: 0.40, blue: 0.32))
        }
        .padding(.top, 4)
    }
    
    // MARK: - Defter Butonu
    private var notebookButton: some View {
        Button {
            let impact = UIImpactFeedbackGenerator(style: .light)
            impact.impactOccurred()
            showNotebook = true
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "book.closed.fill")
                if !favManager.favorites.isEmpty {
                    Text("\(favManager.favorites.count)")
                        .font(.caption2)
                        .fontWeight(.bold)
                }
            }
            .foregroundColor(Color(red: 0.40, green: 0.25, blue: 0.15))
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(Color.white.opacity(0.6))
            .clipShape(Capsule())
        }
    }
    
    // MARK: - AI Durum Butonu
    private var aiStatusToggle: some View {
        Button {
            let impact = UIImpactFeedbackGenerator(style: .light)
            impact.impactOccurred()
            preferAI.toggle()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: preferAI ? "sparkles" : "leaf.fill")
                    .font(.caption2)
                if preferAI {
                    let quota = QuotaManager.shared.remainingAIQuota
                    Text(quota > 0 ? "Özel (\(quota)/3)" : "Hak Doldu")
                        .font(.caption2)
                        .fontWeight(.bold)
                } else {
                    Text("Geleneksel")
                        .font(.caption2)
                        .fontWeight(.bold)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(preferAI ? Color.purple.opacity(0.15) : Color.brown.opacity(0.15))
            .foregroundColor(preferAI ? .purple : Color(red: 0.40, green: 0.25, blue: 0.15))
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(preferAI ? Color.purple.opacity(0.3) : Color.brown.opacity(0.3), lineWidth: 1)
            )
        }
    }
    
    // MARK: - Kategori Seçici
    private var categoryPickerView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(NiyetCategory.allCases) { cat in
                    let isSelected = selectedCategory == cat
                    Button {
                        let impact = UIImpactFeedbackGenerator(style: .light)
                        impact.impactOccurred()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedCategory = cat
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: cat.icon)
                                .font(.caption)
                            Text(cat.title)
                                .font(.caption)
                                .fontWeight(isSelected ? .bold : .medium)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            isSelected
                            ? Color(red: 0.45, green: 0.28, blue: 0.18)
                            : Color.white.opacity(0.7)
                        )
                        .foregroundColor(isSelected ? .white : Color(red: 0.35, green: 0.25, blue: 0.18))
                        .clipShape(Capsule())
                        .shadow(color: .black.opacity(isSelected ? 0.15 : 0.04), radius: 3, y: 1)
                    }
                }
            }
            .padding(.horizontal, 4)
        }
    }
    
    // MARK: - Başlangıç Tavşan Tezgâhı
    private var initialRabbitBoxView: some View {
        VStack(spacing: 16) {
            ZStack {
                // Dış Işıma
                Circle()
                    .fill(Color(red: 0.85, green: 0.65, blue: 0.45).opacity(0.15))
                    .frame(width: 195, height: 195)
                
                // Sanatsal Tavşan İllüstrasyonu
                Image("RabbitArtwork")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 175, height: 175)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(Color(red: 0.78, green: 0.68, blue: 0.55), lineWidth: 3.5)
                    )
                    .shadow(color: .black.opacity(0.14), radius: 10, y: 5)
            }
            
            VStack(spacing: 4) {
                Text("Tavşan kutuda kısmetini bekliyor")
                    .font(.system(.headline, design: .serif))
                    .foregroundColor(Color(red: 0.35, green: 0.22, blue: 0.15))
                
                Text("Bir kategori seç ve aşağıdaki butona dokun")
                    .font(.system(.caption, design: .serif))
                    .foregroundColor(.secondary)
            }
        }
    }
    
    // MARK: - Tavşan Zarf Çekerken
    private var rabbitPickingView: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Color(red: 0.88, green: 0.70, blue: 0.50).opacity(0.25))
                    .frame(width: 180, height: 180)
                    .scaleEffect(1.0 + (rabbitBounce / -40))
                
                Image("RabbitArtwork")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 160, height: 160)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(Color(red: 0.88, green: 0.38, blue: 0.30), lineWidth: 3)
                    )
                    .shadow(color: .black.opacity(0.16), radius: 8, y: 4)
                    .offset(y: rabbitBounce)
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) {
                    rabbitBounce = -10
                }
            }
            .onDisappear {
                rabbitBounce = 0
            }
            
            VStack(spacing: 6) {
                ProgressView()
                    .tint(Color(red: 0.45, green: 0.28, blue: 0.18))
                
                Text("Tavşan en güzel niyet zarfını seçiyor...")
                    .font(.system(.subheadline, design: .serif, weight: .medium))
                    .foregroundColor(Color(red: 0.40, green: 0.25, blue: 0.18))
            }
        }
    }
    
    // MARK: - Açılan Niyet Kartı
    private func revealedFortuneCard(mani: Mani) -> some View {
        VStack(spacing: 0) {
            // Kart Üst Başlık & Favori Kalbi
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: selectedCategory.icon)
                    Text(selectedCategory.title)
                }
                .font(.system(size: 11, weight: .bold, design: .serif))
                .foregroundColor(Color(red: 0.45, green: 0.28, blue: 0.18))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color(red: 0.94, green: 0.89, blue: 0.80))
                .clipShape(Capsule())
                
                Spacer()
                
                if mani.source == "ai" {
                    Label("Özel Kısmet", systemImage: "sparkles")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.purple)
                }
                
                // Favoriye Ekleme Kalbi
                Button {
                    let impact = UIImpactFeedbackGenerator(style: .medium)
                    impact.impactOccurred()
                    favManager.toggleFavorite(mani: mani)
                } label: {
                    Image(systemName: favManager.isFavorite(mani: mani) ? "heart.fill" : "heart")
                        .font(.system(size: 18))
                        .foregroundColor(favManager.isFavorite(mani: mani) ? .red : Color(red: 0.60, green: 0.48, blue: 0.38))
                        .padding(4)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            HStack {
                Rectangle().frame(height: 1).foregroundColor(Color(red: 0.80, green: 0.70, blue: 0.58))
                Text("✦").font(.caption2).foregroundColor(Color(red: 0.70, green: 0.55, blue: 0.42))
                Rectangle().frame(height: 1).foregroundColor(Color(red: 0.80, green: 0.70, blue: 0.58))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            
            Spacer()
            
            // 4 Satırlık Mani Metni
            VStack(spacing: 10) {
                ForEach(mani.lines, id: \.self) { line in
                    Text(line)
                        .font(.system(size: 19, weight: .medium, design: .serif))
                        .foregroundColor(Color(red: 0.20, green: 0.15, blue: 0.12))
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                }
            }
            .padding(.horizontal, 16)
            
            Spacer()
            
            HStack {
                Rectangle().frame(height: 1).foregroundColor(Color(red: 0.80, green: 0.70, blue: 0.58))
                Text("✦").font(.caption2).foregroundColor(Color(red: 0.70, green: 0.55, blue: 0.42))
                Rectangle().frame(height: 1).foregroundColor(Color(red: 0.80, green: 0.70, blue: 0.58))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            
            // Kart Altlığı: Mühür & QR Kod
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color(red: 0.72, green: 0.20, blue: 0.16))
                        .frame(width: 44, height: 44)
                        .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                    
                    Circle()
                        .strokeBorder(Color.white.opacity(0.4), lineWidth: 1)
                        .frame(width: 38, height: 38)
                    
                    VStack(spacing: 0) {
                        Text("TAVŞAN")
                            .font(.system(size: 6, weight: .bold))
                            .foregroundColor(.white)
                        Text("🐰")
                            .font(.system(size: 14))
                        Text("NİYETİ")
                            .font(.system(size: 6, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .scaleEffect(sealScale)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("TAVŞAN NİYETİ")
                        .font(.system(size: 11, weight: .bold, design: .serif))
                        .foregroundColor(Color(red: 0.30, green: 0.20, blue: 0.15))
                    Text("Kısmetine inat etme, sabret!")
                        .font(.system(size: 9, design: .serif))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if let qrImage = QRCodeGenerator.generate(from: appStoreUrl) {
                    Image(uiImage: qrImage)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 40, height: 40)
                        .background(Color.white)
                        .cornerRadius(4)
                        .shadow(color: .black.opacity(0.08), radius: 2)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 14)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 360)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(red: 0.99, green: 0.98, blue: 0.94))
                .shadow(color: Color(red: 0.35, green: 0.25, blue: 0.15).opacity(0.18), radius: 14, y: 8)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(Color(red: 0.85, green: 0.76, blue: 0.65), lineWidth: 1.5)
                .padding(3)
                .overlay(
                    RoundedRectangle(cornerRadius: 15)
                        .strokeBorder(Color(red: 0.85, green: 0.76, blue: 0.65).opacity(0.4), lineWidth: 1)
                        .padding(6)
                )
        )
    }
    
    // MARK: - Aksiyon Butonları & Paylaşım
    private var actionControlsView: some View {
        VStack(spacing: 10) {
            Button {
                pullNiyetWithAnimation()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "hand.tap.fill")
                    Text(currentMani == nil ? "Niyet Çek" : "Yeni Niyet Çek")
                        .font(.headline)
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.48, green: 0.30, blue: 0.20), Color(red: 0.38, green: 0.22, blue: 0.14)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .shadow(color: Color(red: 0.40, green: 0.25, blue: 0.15).opacity(0.35), radius: 6, y: 3)
            }
            .disabled(isLoading)
            
            if let mani = currentMani {
                HStack(spacing: 16) {
                    // Metin Paylaşımı
                    let shareText = """
                    📜 Tavşan Niyeti:
                    
                    \(mani.lines.joined(separator: "\n"))
                    
                    Sen de niyetini çek: \(appStoreUrl)
                    """
                    
                    ShareLink(item: shareText) {
                        Label("Metin Olarak Paylaş", systemImage: "text.bubble")
                            .font(.system(.caption, design: .serif, weight: .semibold))
                            .foregroundColor(Color(red: 0.45, green: 0.28, blue: 0.18))
                    }
                    
                    Text("•").foregroundColor(.secondary)
                    
                    // Görsel Olarak Paylaş (ImageRenderer ile Vintage Kart İhracı)
                    if let cardImage = renderCardImage(mani: mani) {
                        ShareLink(
                            item: Image(uiImage: cardImage),
                            preview: SharePreview("Tavşan Niyeti Kartım", image: Image(uiImage: cardImage))
                        ) {
                            Label("Kart Resmi Olarak Paylaş", systemImage: "photo")
                                .font(.system(.caption, design: .serif, weight: .semibold))
                                .foregroundColor(Color(red: 0.45, green: 0.28, blue: 0.18))
                        }
                    }
                }
                .padding(.top, 4)
            }
        }
    }
    
    // MARK: - ImageRenderer ile Kart Görseli Üretme (iOS 16+)
    @MainActor
    private func renderCardImage(mani: Mani) -> UIImage? {
        let cardToRender = revealedFortuneCard(mani: mani)
            .padding(16)
            .background(Color(red: 0.98, green: 0.96, blue: 0.92))
            .frame(width: 360, height: 420)
        
        let renderer = ImageRenderer(content: cardToRender)
        renderer.scale = 2.0 // Yüksek çözünürlük
        return renderer.uiImage
    }
    
    // MARK: - Animasyonlu Niyet Çekme Mantığı
    private func pullNiyetWithAnimation() {
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()
        AudioServicesPlaySystemSound(1104)
        
        withAnimation(.easeOut(duration: 0.25)) {
            cardOffset = 100
            cardOpacity = 0.0
            isFlipped = false
            sealScale = 0.0
        }
        
        isLoading = true
        
        Task {
            let niyet = await service.fetchNiyet(category: selectedCategory, preferAI: preferAI)
            
            await MainActor.run {
                self.currentMani = niyet
                self.isLoading = false
                
                // Geçmişe otomatik ekle
                self.favManager.addToHistory(mani: niyet)
                
                let successHaptic = UINotificationFeedbackGenerator()
                successHaptic.notificationOccurred(.success)
                AudioServicesPlaySystemSound(1057)
                
                withAnimation(.spring(response: 0.65, dampingFraction: 0.72)) {
                    cardOffset = 0
                    cardOpacity = 1.0
                    isFlipped = true
                }
                
                withAnimation(.spring(response: 0.4, dampingFraction: 0.5).delay(0.25)) {
                    sealScale = 1.0
                }
            }
        }
    }
}
