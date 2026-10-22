import SwiftUI

public struct NiyetDefteriView: View {
    @ObservedObject private var manager = FavoritesManager.shared
    @ObservedObject private var quotaManager = QuotaManager.shared
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedTab: Int = 0 // 0: Favoriler, 1: Geçmiş, 2: Gizlilik & KVKK
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.98, green: 0.96, blue: 0.93)
                    .ignoresSafeArea()
                
                VStack(spacing: 16) {
                    // Segment Seçici (3 Sekmeli)
                    Picker("Sayfa", selection: $selectedTab) {
                        Text("Favoriler (\(manager.favorites.count))").tag(0)
                        Text("Geçmiş (\(manager.history.count))").tag(1)
                        Text("Gizlilik & KVKK").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    .padding(.top, 8)
                    
                    if selectedTab == 0 {
                        favoritesList
                    } else if selectedTab == 1 {
                        historyList
                    } else {
                        privacyAndKvkkView
                    }
                }
            }
            .navigationTitle("📖 Niyet Defterim")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                    .foregroundColor(Color(red: 0.45, green: 0.28, blue: 0.18))
                    .fontWeight(.bold)
                }
            }
        }
    }
    
    // MARK: - Favoriler Listesi
    private var favoritesList: some View {
        Group {
            if manager.favorites.isEmpty {
                emptyStateView(
                    icon: "heart.slash",
                    title: "Henüz Favorin Yok",
                    subtitle: "Beğendiğin niyetlerin üzerindeki kalp butonuna dokunarak buraya ekleyebilirsin."
                )
            } else {
                List {
                    ForEach(manager.favorites) { mani in
                        ManiRowView(mani: mani)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .padding(.vertical, 4)
                    }
                    .onDelete(perform: manager.removeFromFavorites)
                }
                .listStyle(.plain)
            }
        }
    }
    
    // MARK: - Geçmiş Listesi
    private var historyList: some View {
        Group {
            if manager.history.isEmpty {
                emptyStateView(
                    icon: "clock.arrow.circlepath",
                    title: "Geçmiş Temiz",
                    subtitle: "Çektiğin tüm niyetler burada kronolojik olarak listelenir."
                )
            } else {
                VStack(spacing: 8) {
                    HStack {
                        Spacer()
                        Button(role: .destructive) {
                            manager.clearAllHistory()
                        } label: {
                            Label("Geçmişi Temizle", systemImage: "trash")
                                .font(.caption)
                        }
                        .padding(.trailing)
                    }
                    
                    List {
                        ForEach(manager.history) { mani in
                            ManiRowView(mani: mani)
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .padding(.vertical, 4)
                        }
                        .onDelete(perform: manager.removeFromHistory)
                    }
                    .listStyle(.plain)
                }
            }
        }
    }
    
    // MARK: - Gizlilik ve KVKK Metni (SRS v2 Madde 6)
    private var privacyAndKvkkView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Günlük Kota Bilgi Kartı (SRS v2 Madde 5)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Label("Günlük Kısmet Kotası", systemImage: "chart.bar.fill")
                            .font(.headline)
                            .foregroundColor(Color(red: 0.45, green: 0.28, blue: 0.18))
                        Spacer()
                        Text("\(quotaManager.remainingAIQuota) / \(quotaManager.dailyMaxAIQuota) Hak Kaldı")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(.purple)
                    }
                    
                    Text("Yapay zeka ile günde 3 adet özel niyet çekebilirsin. Hakların her gece yarısı yenilenir. 500'lük geleneksel mani havuzundan ise dilediğin kadar sınırsız niyet çekebilirsin.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(14)
                .background(Color.white)
                .cornerRadius(12)
                .shadow(color: .black.opacity(0.04), radius: 3)
                
                // KVKK & Gizlilik Açıklaması
                VStack(alignment: .leading, spacing: 10) {
                    Label("KVKK ve Gizlilik Bildirimi", systemImage: "shield.checkerboard")
                        .font(.headline)
                        .foregroundColor(Color(red: 0.35, green: 0.22, blue: 0.15))
                    
                    Text("""
                    • **Kişisel Veri Gönderilmez:** Uygulama kullanıcı adı, e-posta, konum veya kimlik bilgisi toplamaz. Yapay zekaya (Google Gemini) hiçbir kişisel veri iletilmez.
                    
                    • **Yerel Saklama:** Favorilediğiniz maniler ve geçmiş niyetleriniz yalnızca cihazınızda yerel olarak saklanır; hiçbir sunucuya aktarılmaz.
                    
                    • **Çevrimdışı Çalışma:** Uygulama tamamen internetsiz çalışabilen 500 adetlik gömülü bir halk edebiyatı arşivine sahiptir.
                    
                    • **Ücretsiz Kültürel Proje:** Bu uygulama geleneksel sokak niyetçiliği kültürünü yaşatmak amacıyla tasarlanmış, kar amacı gütmeyen kültürel bir deneyimdir.
                    """)
                    .font(.footnote)
                    .lineSpacing(4)
                    .foregroundColor(Color(red: 0.30, green: 0.25, blue: 0.20))
                }
                .padding(16)
                .background(Color.white)
                .cornerRadius(12)
                .shadow(color: .black.opacity(0.04), radius: 3)
            }
            .padding()
        }
    }
    
    // MARK: - Boş Durum Görünümü
    private func emptyStateView(icon: String, title: String, subtitle: String) -> some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundColor(Color(red: 0.65, green: 0.55, blue: 0.45))
            
            Text(title)
                .font(.system(.headline, design: .serif))
                .foregroundColor(Color(red: 0.35, green: 0.22, blue: 0.15))
            
            Text(subtitle)
                .font(.system(.subheadline, design: .serif))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
        }
    }
}

// MARK: - Mani Satır Tasarımı
struct ManiRowView: View {
    let mani: Mani
    @ObservedObject private var manager = FavoritesManager.shared
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 4) {
                    Text(categoryIcon(for: mani.category))
                    Text(mani.category.capitalized)
                }
                .font(.caption2)
                .fontWeight(.bold)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color(red: 0.94, green: 0.89, blue: 0.80))
                .clipShape(Capsule())
                
                if mani.source == "ai" {
                    Label("AI", systemImage: "sparkles")
                        .font(.caption2)
                        .foregroundColor(.purple)
                }
                
                Spacer()
                
                Button {
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()
                    manager.toggleFavorite(mani: mani)
                } label: {
                    Image(systemName: manager.isFavorite(mani: mani) ? "heart.fill" : "heart")
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                ForEach(mani.lines, id: \.self) { line in
                    Text(line)
                        .font(.system(size: 15, design: .serif))
                        .foregroundColor(Color(red: 0.25, green: 0.20, blue: 0.16))
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color(red: 0.88, green: 0.82, blue: 0.72), lineWidth: 1)
        )
    }
    
    private func categoryIcon(for cat: String) -> String {
        switch cat {
        case "ask": return "❤️"
        case "kariyer": return "💼"
        case "sans": return "🍀"
        default: return "🌸"
        }
    }
}
