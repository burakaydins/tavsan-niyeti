import SwiftUI

/// Günün Oyunu: her gün herkese aynı beş mani; kafiyeye uyan eksik dize bulunur
enum GununOyunu {
    static let soruSayisi = 5

    struct Soru: Identifiable {
        let id: Int
        let mani: Mani
        let eksik: Int
        let secenekler: [String]
        var dogru: String { mani.lines[eksik] }
    }

    static func sorular(havuz: [Mani], date: Date = Date()) -> [Soru] {
        guard havuz.count > 100 else { return [] }
        var sira = havuz.indices.map { $0 }
        var rastgele = Uretec(tohum: UInt64(abs(gun(date))))
        sira.shuffle(using: &rastgele)
        return sira.prefix(soruSayisi).enumerated().map { no, yer in
            let mani = havuz[yer]
            let eksik = Bool.random(using: &rastgele) ? 1 : 3
            // Yanlış seçenekler aynı konudan ama ilk dizeyle kafiyesiz: doğru cevap tektir
            let yanlis = havuz
                .filter { $0.category == mani.category && !ManiOlcusu.kafiyeli($0.lines[eksik], mani.lines[0]) }
                .shuffled(using: &rastgele)
                .prefix(2)
                .map { $0.lines[eksik] }
            return Soru(id: no, mani: mani, eksik: eksik, secenekler: (yanlis + [mani.lines[eksik]]).shuffled(using: &rastgele))
        }
    }

    /// Takvim günü numarası; seri hesabı ve günün soruları için
    static func gun(_ date: Date = Date()) -> Int {
        let cal = Calendar.current
        let baslangic = DateComponents(calendar: cal, year: 2026, month: 1, day: 1).date ?? .distantPast
        return cal.dateComponents([.day], from: baslangic, to: cal.startOfDay(for: date)).day ?? 0
    }

    /// Aynı tohumla her telefonda aynı sırayı veren üreteç (SplitMix64)
    private struct Uretec: RandomNumberGenerator {
        var durum: UInt64
        init(tohum: UInt64) { durum = tohum }
        mutating func next() -> UInt64 {
            durum &+= 0x9E3779B97F4A7C15
            var z = durum
            z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
            z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
            return z ^ (z >> 31)
        }
    }
}

/// Oyunun günlük puanı ve üst üste oynanan gün sayısı; yalnızca telefonda
@MainActor
final class OyunStore: ObservableObject {
    static let shared = OyunStore()
    @AppStorage("oyun_gun") private var sonGun = -1
    @AppStorage("oyun_puan") private var puan = 0
    @AppStorage("oyun_seri") private(set) var seri = 0

    var bugunkuPuan: Int? { sonGun == GununOyunu.gun() ? puan : nil }

    /// Günün ilk sonucu sayılır; tekrar oynamak puanı değiştirmez
    func bitir(puan yeni: Int) {
        let bugun = GununOyunu.gun()
        guard sonGun != bugun else { return }
        objectWillChange.send()
        seri = sonGun == bugun - 1 ? seri + 1 : 1
        puan = yeni
        sonGun = bugun
    }
}

struct GununOyunuView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = OyunStore.shared
    @State private var sorular = GununOyunu.sorular(havuz: NiyetService.shared.havuz)
    @State private var no = 0
    @State private var secilen: String? = nil
    @State private var puan = 0

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                ScrollView {
                    Group {
                        if no < sorular.count { soru(sorular[no]) } else { sonuc }
                    }
                    .readableContent(maxWidth: 560)
                    .padding(20)
                }
            }
            .navigationTitle("Günün Oyunu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Kapat") { dismiss() } }
            }
        }
        .tint(Theme.muhur)
    }

    private func soru(_ s: GununOyunu.Soru) -> some View {
        VStack(spacing: 18) {
            Text("\(no + 1). mani / \(sorular.count)")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(Theme.ikincil)

            VStack(spacing: 8) {
                ForEach(0..<4, id: \.self) { i in
                    Text(i == s.eksik && secilen == nil ? "· · · · · · ·" : s.mani.lines[i])
                        .font(Theme.maniLine(.title3))
                        .foregroundColor(i == s.eksik ? Theme.muhur : Theme.metin)
                        .accessibilityLabel(i == s.eksik && secilen == nil ? "Eksik dize" : s.mani.lines[i])
                }
            }
            .frame(maxWidth: .infinity)
            .atolyeKarti()

            Text("Hangi dize kafiyeye uyuyor?")
                .font(.system(.headline, design: .serif))
                .foregroundColor(Theme.metin)

            ForEach(s.secenekler, id: \.self) { secenek in
                Button { sec(secenek, s) } label: {
                    HStack {
                        Text(secenek).font(Theme.maniLine(.body))
                        Spacer()
                        if secilen != nil, secenek == s.dogru || secenek == secilen {
                            Image(systemName: secenek == s.dogru ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundColor(secenek == s.dogru ? Theme.altin : Theme.muhur)
                        }
                    }
                    .foregroundColor(Theme.metin)
                    .frame(minHeight: 28)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(secilen != nil)
                .atolyeKarti()
                .accessibilityIdentifier("secenek")
            }

            if secilen != nil {
                Button(no + 1 < sorular.count ? "Sıradaki mani" : "Sonucu gör") {
                    secilen = nil
                    no += 1
                    if no == sorular.count { store.bitir(puan: puan) }
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
    }

    private func sec(_ secenek: String, _ s: GununOyunu.Soru) {
        let dogru = secenek == s.dogru
        UINotificationFeedbackGenerator().notificationOccurred(dogru ? .success : .error)
        if dogru { puan += 1 }
        withAnimation(.easeInOut(duration: 0.2)) { secilen = secenek }
    }

    private var sonuc: some View {
        VStack(spacing: 14) {
            EmptyStateView(
                icon: "checkmark.seal",
                title: "\(sorular.count) manide \(puan) doğru",
                message: "\(store.seri) gündür üst üste oynuyorsun. Yarın beş yeni mani var."
            )
            Button("Atölyeye dön") { dismiss() }
                .buttonStyle(PrimaryButtonStyle())
        }
    }
}
