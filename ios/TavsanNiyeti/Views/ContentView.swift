import SwiftUI

public struct ContentView: View {
    @StateObject private var service = NiyetService.shared
    
    @State private var selectedCategory: NiyetCategory = .genel
    @State private var currentMani: Mani? = nil
    @State private var isLoading: Bool = false
    @State private var preferAI: Bool = true
    @State private var cardScale: CGFloat = 0.8
    @State private var cardOpacity: Double = 0.0
    
    private let appStoreUrl = "https://apps.apple.com/app/id000000000" // Yayınlandığında gerçek App Store ID gelecek
    
    public init() {}

    public var body: some View {
        NavigationStack {
            ZStack {
                // Arka Plan: Sıcak pastel nostaljik gradyan
                LinearGradient(
                    colors: [Color(red: 0.98, green: 0.96, blue: 0.93), Color(red: 0.93, green: 0.90, blue: 0.85)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 20) {
                    headerView
                    
                    categoryPickerView
                    
                    Spacer()
                    
                    if isLoading {
                        rabbitThinkingView
                    } else if let mani = currentMani {
                        niyetCardView(mani: mani)
                            .scaleEffect(cardScale)
                            .opacity(cardOpacity)
                            .onAppear {
                                withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                                    cardScale = 1.0
                                    cardOpacity = 1.0
                                }
                            }
                    } else {
                        idleRabbitBoxView
                    }
                    
                    Spacer()
                    
                    actionButtonsView
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Toggle(isOn: $preferAI) {
                        Image(systemName: preferAI ? "sparkles" : "bolt.slash")
                    }
                    .toggleStyle(.button)
                    .tint(.purple)
                    .help(preferAI ? "Gemini AI Etkin" : "Yalnızca Yerel Havuz")
                }
            }
        }
    }
    
    // MARK: - Header
    private var headerView: some View {
        VStack(spacing: 4) {
            Text("🐰 TAVŞAN NİYETİ 📜")
                .font(.system(.title2, design: .serif, weight: .bold))
                .foregroundColor(Color(red: 0.35, green: 0.25, blue: 0.20))
            
            Text("Kısmetini seç, tavşan niyetini çeksin")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - Kategori Seçici
    private var categoryPickerView: some View {
        HStack(spacing: 8) {
            ForEach(NiyetCategory.allCases) { cat in
                Button {
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()
                    selectedCategory = cat
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: cat.icon)
                            .font(.caption)
                        Text(cat.title)
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(
                        selectedCategory == cat
                        ? Color(red: 0.45, green: 0.30, blue: 0.22)
                        : Color.white.opacity(0.8)
                    )
                    .foregroundColor(selectedCategory == cat ? .white : .primary)
                    .clipShape(Capsule())
                    .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
                }
            }
        }
    }
    
    // MARK: - Boş / İlk Durum (Tavşan Kutusu)
    private var idleRabbitBoxView: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.7))
                    .frame(width: 140, height: 140)
                    .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
                
                Text("🐇")
                    .font(.system(size: 72))
            }
            
            Text("Tavşan kutusunda bekliyor.\nBir kategori seç ve kısmetine dokun!")
                .font(.system(.callout, design: .serif))
                .multilineTextAlignment(.center)
                .foregroundColor(Color(red: 0.40, green: 0.30, blue: 0.25))
                .padding(.horizontal)
        }
    }
    
    // MARK: - Niyet Çekilirken (Tavşan Düşünüyor)
    private var rabbitThinkingView: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.85))
                    .frame(width: 130, height: 130)
                
                Text("🥕")
                    .font(.system(size: 56))
                    .offset(y: -10)
            }
            
            ProgressView()
                .tint(Color(red: 0.45, green: 0.30, blue: 0.22))
            
            Text("Tavşan en güzel niyet zarfını seçiyor...")
                .font(.system(.subheadline, design: .serif))
                .foregroundColor(Color(red: 0.45, green: 0.30, blue: 0.22))
        }
    }
    
    // MARK: - Niyet Kartı (Vintage Kağıt Tasarımı)
    private func niyetCardView(mani: Mani) -> some View {
        VStack(spacing: 16) {
            // Üst Başlık & Rozet
            HStack {
                Label(selectedCategory.title, systemImage: selectedCategory.icon)
                    .font(.caption2)
                    .fontWeight(.bold)
                    .textCase(.uppercase)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(red: 0.90, green: 0.85, blue: 0.78))
                    .clipShape(Capsule())
                
                Spacer()
                
                if mani.source == "ai" {
                    Label("Özel Niyet", systemImage: "sparkles")
                        .font(.caption2)
                        .foregroundColor(.purple)
                }
            }
            
            Divider()
                .background(Color(red: 0.80, green: 0.72, blue: 0.62))
            
            // 4 Satırlı Mani
            VStack(spacing: 8) {
                ForEach(mani.lines, id: \.self) { line in
                    Text(line)
                        .font(.system(.title3, design: .serif, weight: .medium))
                        .foregroundColor(Color(red: 0.22, green: 0.18, blue: 0.15))
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.vertical, 12)
            
            Divider()
                .background(Color(red: 0.80, green: 0.72, blue: 0.62))
            
            // Kart Alt Bilgisi: App Store QR Kodu
            HStack(spacing: 12) {
                if let qrImage = QRCodeGenerator.generate(from: appStoreUrl) {
                    Image(uiImage: qrImage)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 44, height: 44)
                        .background(Color.white)
                        .cornerRadius(6)
                        .shadow(radius: 1)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tavşan Niyeti")
                        .font(.caption)
                        .fontWeight(.bold)
                    Text("Sen de niyetini çek • App Store")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(red: 0.99, green: 0.98, blue: 0.94))
                .shadow(color: .black.opacity(0.12), radius: 10, y: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color(red: 0.85, green: 0.78, blue: 0.68), lineWidth: 1.5)
        )
    }
    
    // MARK: - Aksiyon Butonları
    private var actionButtonsView: some View {
        VStack(spacing: 12) {
            Button {
                pullNiyet()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "hand.tap.fill")
                    Text(currentMani == nil ? "Niyet Çek" : "Başka Bir Niyet Çek")
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color(red: 0.45, green: 0.30, blue: 0.22))
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: Color(red: 0.45, green: 0.30, blue: 0.22).opacity(0.3), radius: 6, y: 3)
            }
            .disabled(isLoading)
            
            if let mani = currentMani {
                let shareText = """
                📜 Tavşan Niyeti:
                
                \(mani.lines.joined(separator: "\n"))
                
                Sen de niyetini çek: \(appStoreUrl)
                """
                
                ShareLink(item: shareText) {
                    HStack(spacing: 6) {
                        Image(systemName: "square.and.arrow.up")
                        Text("Niyeti Paylaş")
                    }
                    .font(.subheadline)
                    .foregroundColor(Color(red: 0.45, green: 0.30, blue: 0.22))
                    .padding(.vertical, 6)
                }
            }
        }
    }
    
    // MARK: - Niyet Çekme Mantığı
    private func pullNiyet() {
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()
        
        cardScale = 0.8
        cardOpacity = 0.0
        isLoading = true
        
        Task {
            let niyet = await service.fetchNiyet(category: selectedCategory, preferAI: preferAI)
            await MainActor.run {
                self.currentMani = niyet
                self.isLoading = false
                
                let successFeedback = UINotificationFeedbackGenerator()
                successFeedback.notificationOccurred(.success)
            }
        }
    }
}
