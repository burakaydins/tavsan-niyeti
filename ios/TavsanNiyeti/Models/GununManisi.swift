import Foundation

/// Günün manisi: yerel 1.500 mani arasından her gün için sabit bir mani seçer.
/// Uygulama ve ana ekran widget'ı aynı dosyayı kullanır; böylece ikisi de aynı gün aynı maniyi gösterir.
/// Seçim yalnızca tarihe bağlıdır, internet gerekmez ve herkese aynı mani çıkar.
public enum GununManisi {
    /// Paketteki maniler.json dosyasını okur (uygulamada da widget'ta da pakete eklidir)
    public static func loadPool(bundle: Bundle = .main) -> [Mani] {
        guard let url = bundle.url(forResource: "maniler", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let pool = try? JSONDecoder().decode(ManiPoolResponse.self, from: data) else {
            return []
        }
        return pool.maniler
    }

    /// Verilen günün manisi
    public static func mani(for date: Date = Date(), in pool: [Mani], calendar: Calendar = .current) -> Mani? {
        guard !pool.isEmpty else { return nil }
        return pool[index(for: date, count: pool.count, calendar: calendar)]
    }

    /// Tarihten sıra numarası: yıl-ay-gün sayısı karıştırılıp havuz boyutuna bölünür.
    /// Ardışık günlerde art arda aynı kategori gelmesin diye büyük bir asal sayıyla çarpılır.
    static func index(for date: Date, count: Int, calendar: Calendar) -> Int {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let year: Int = parts.year ?? 2026
        let month: Int = parts.month ?? 1
        let day: Int = parts.day ?? 1
        let seed = UInt64(year * 10_000 + month * 100 + day)
        return Int((seed &* 2_654_435_761) % UInt64(count))
    }

    /// Bir sonraki gece yarısı (widget bu anda yenilenir)
    public static func nextMidnight(after date: Date = Date(), calendar: Calendar = .current) -> Date {
        calendar.nextDate(after: date, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime)
            ?? date.addingTimeInterval(24 * 60 * 60)
    }
}
