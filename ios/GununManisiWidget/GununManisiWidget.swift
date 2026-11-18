import WidgetKit
import SwiftUI

/// Ana ekran widget'ı: Günün Manisi.
/// Maniler uygulamayla aynı maniler.json dosyasından gelir; seçimi GununManisi yapar, böylece
/// widget ile uygulamanın Maniler sekmesi aynı gün aynı maniyi gösterir. İnternet gerekmez.
@main
struct GununManisiWidgetBundle: WidgetBundle {
    var body: some Widget {
        GununManisiWidget()
    }
}

struct GununManisiWidget: Widget {
    let kind = "GununManisi"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: GununManisiProvider()) { entry in
            GununManisiView(entry: entry)
        }
        .configurationDisplayName("Günün Manisi")
        .description("Her gün yeni bir halk manisi. Dokununca Tavşan Niyeti açılır.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct GununManisiEntry: TimelineEntry {
    let date: Date
    let mani: Mani?
}

struct GununManisiProvider: TimelineProvider {
    private static let ornek = Mani(
        category: NiyetCategory.ask.rawValue,
        lines: ["Bahçede güller açar", "Gönlüm sana koşar", "Bir niyet tut da bak", "Kısmetin seni bulur"]
    )

    func placeholder(in context: Context) -> GununManisiEntry {
        GununManisiEntry(date: Date(), mani: Self.ornek)
    }

    func getSnapshot(in context: Context, completion: @escaping (GununManisiEntry) -> Void) {
        let pool = GununManisi.loadPool()
        completion(GununManisiEntry(date: Date(), mani: GununManisi.mani(in: pool) ?? Self.ornek))
    }

    /// Bugünün ve yarının manisi; gece yarısı yarınınkine geçilir
    func getTimeline(in context: Context, completion: @escaping (Timeline<GununManisiEntry>) -> Void) {
        let pool = GununManisi.loadPool()
        let now = Date()
        let midnight = GununManisi.nextMidnight(after: now)
        let entries = [
            GununManisiEntry(date: now, mani: GununManisi.mani(for: now, in: pool)),
            GununManisiEntry(date: midnight, mani: GununManisi.mani(for: midnight, in: pool))
        ]
        completion(Timeline(entries: entries, policy: .after(GununManisi.nextMidnight(after: midnight))))
    }
}

/// Uygulamanın renkleri (Theme.swift ile aynı)
private enum WidgetRenk {
    static let krem = Color(red: 0xF6 / 255, green: 0xEE / 255, blue: 0xDF / 255)
    static let metin = Color(red: 0x2E / 255, green: 0x1E / 255, blue: 0x15 / 255)
    static let ikincil = Color(red: 0x8C / 255, green: 0x6E / 255, blue: 0x55 / 255)
    static let muhur = Color(red: 0xA8 / 255, green: 0x32 / 255, blue: 0x2A / 255)
    static let altin = Color(red: 0xB9 / 255, green: 0x8B / 255, blue: 0x3E / 255)
}

struct GununManisiView: View {
    let entry: GununManisiEntry
    @Environment(\.widgetFamily) private var family

    private var lines: [String] {
        entry.mani?.lines ?? ["Zarflar hazırlanıyor…"]
    }

    private var categoryTitle: String {
        entry.mani.map { NiyetCategory.label(for: $0.category).title } ?? ""
    }

    var body: some View {
        VStack(alignment: .leading, spacing: family == .systemSmall ? 6 : 8) {
            HStack(spacing: 4) {
                Image(systemName: "sun.max.fill")
                    .foregroundColor(WidgetRenk.altin)
                Text("Günün Manisi")
                    .foregroundColor(WidgetRenk.muhur)
                Spacer(minLength: 2)
                if family != .systemSmall, !categoryTitle.isEmpty {
                    Text(categoryTitle)
                        .foregroundColor(WidgetRenk.ikincil)
                }
            }
            .font(.system(size: 11, weight: .semibold))
            .lineLimit(1)

            Spacer(minLength: 0)

            VStack(alignment: family == .systemSmall ? .leading : .center, spacing: 2) {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(.system(size: family == .systemSmall ? 13 : 16, design: .serif).italic())
                        .foregroundColor(WidgetRenk.metin)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
            .frame(maxWidth: .infinity, alignment: family == .systemSmall ? .leading : .center)

            Spacer(minLength: 0)
        }
        .widgetBackground(WidgetRenk.krem)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Günün manisi: \(lines.joined(separator: ", "))")
    }
}

private extension View {
    /// iOS 17 ve sonrasında widget arka planı containerBackground ile verilmelidir
    @ViewBuilder
    func widgetBackground(_ color: Color) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(color, for: .widget)
        } else {
            self.padding().background(color)
        }
    }
}
