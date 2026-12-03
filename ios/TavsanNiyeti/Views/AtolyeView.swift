import SwiftUI

/// Mani Atölyesi (açılış sekmesi): kullanıcı kendi manisini yazar, hece ve kafiye yazarken denetlenir,
/// biten mani tavşanın zarfıyla bir arkadaşa gönderilir.
struct AtolyeView: View {
    @ObservedObject private var store = AtolyeStore.shared
    @ObservedObject private var oyun = OyunStore.shared
    @FocusState private var odak: Int?
    @State private var gonderilecek: Mani? = nil
    @State private var silinecek: Mani? = nil
    @State private var duzenlenecek: Mani? = nil
    @State private var oyunAcik = false
    @State private var sozluk = KafiyeSozlugu(maniler: [])

    private let ornek = ["Bahçede yeşil fidan", "Gönlümü aldın bir an", "Sensiz geçen her gece", "Bitmez bana bir zaman"]

    private var dizeler: [String] { store.taslak.dizeler }
    private var dolu: Bool { dizeler.allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty } }
    private var tamam: Bool { ManiOlcusu.tamam(dizeler) }

    var body: some View {
        ZStack {
            Theme.background
            ScrollViewReader { kaydir in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ScreenHeader(title: "Mani Atölyesi", subtitle: "Kendi manini yaz, tavşanın zarfıyla gönder")
                        .id("bas")
                    yazmaKarti
                    oyunKarti
                    if !store.maniler.isEmpty { manilerim }
                }
                .readableContent()
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: store.taslak.duzenlenen) { id in
                // Düzenle'ye basınca yazma alanı görünsün
                if id != nil { withAnimation { kaydir.scrollTo("bas", anchor: .top) } }
            }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Bitti") { odak = nil }
            }
        }
        .onAppear { sozluk = KafiyeSozlugu(maniler: NiyetService.shared.havuz) }
        .sheet(item: $gonderilecek) { ZarfGonderView(mani: $0).genisSayfa() }
        .sheet(isPresented: $oyunAcik) { GununOyunuView().genisSayfa() }
        .alert("Yazdığın taslak silinsin mi?", isPresented: Binding(get: { duzenlenecek != nil }, set: { if !$0 { duzenlenecek = nil } })) {
            Button("Taslağı sil ve düzenle", role: .destructive) {
                if let mani = duzenlenecek { store.duzenle(mani) }
            }
            Button("Vazgeç", role: .cancel) {}
        }
        .confirmationDialog(
            "Bu mani silinsin mi?",
            isPresented: Binding(get: { silinecek != nil }, set: { if !$0 { silinecek = nil } }),
            titleVisibility: .visible
        ) {
            Button("Maniyi sil", role: .destructive) {
                if let mani = silinecek { store.sil(mani) }
                silinecek = nil
            }
            Button("Vazgeç", role: .cancel) { silinecek = nil }
        }
    }

    // MARK: - Yazma kartı

    private var yazmaKarti: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                konuSecici
                Spacer()
                if !store.taslak.bos {
                    Button("Temizle") { store.taslak = .init(kategori: store.taslak.kategori) }
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(Theme.muhur)
                }
            }

            ForEach(0..<4, id: \.self) { satir($0) }

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: tamam ? "checkmark.seal.fill" : "info.circle")
                    .foregroundColor(tamam ? Theme.altin : Theme.ikincil)
                Text(durum)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.footnote)
            .foregroundColor(tamam ? Theme.metin : Theme.ikincil)
            .accessibilityElement(children: .combine)

            Button {
                odak = nil
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                gonderilecek = store.kaydet()
            } label: {
                Label("Kaydet ve zarfa koy", systemImage: "envelope")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(!dolu)
            .opacity(dolu ? 1 : 0.45)
        }
        .atolyeKarti()
    }

    private var durum: String {
        if tamam { return "Manin tamam: dört dize, yedişer hece, kafiyesi yerinde." }
        if store.taslak.bos { return "Dört dize yaz, her dize 7 hece olsun. A harfli dizeler birbiriyle kafiyeli, B serbest." }
        if dolu { return "Ölçü ya da kafiye tam değil. İstersen düzelt, istersen böyle gönder." }
        return "Yazdıkça heceleri ve kafiyeyi senin için sayıyoruz."
    }

    private var konuSecici: some View {
        Menu {
            Picker("Konu", selection: $store.taslak.kategori) {
                ForEach(NiyetCategory.allCases) { Label($0.title, systemImage: $0.icon).tag($0) }
            }
        } label: {
            HStack(spacing: 4) {
                TagChip(icon: store.taslak.kategori.icon, title: store.taslak.kategori.title)
                Image(systemName: "chevron.down").font(.caption2.weight(.semibold)).foregroundColor(Theme.vurgu)
            }
        }
        .accessibilityLabel("Konu: \(store.taslak.kategori.title)")
    }

    private func satir(_ i: Int) -> some View {
        let hece = ManiOlcusu.hece(dizeler[i])
        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 10) {
                Text(ManiOlcusu.duzen[i])
                    .font(.system(.subheadline, design: .serif).weight(.bold))
                    .foregroundColor(ManiOlcusu.duzen[i] == "A" ? Theme.muhur : Theme.ikincil)
                    .frame(width: 18)
                    .accessibilityHidden(true)
                TextField(ornek[i], text: Binding(
                    get: { store.taslak.dizeler[i] },
                    set: { store.taslak.dizeler[i] = String($0.prefix(AtolyeStore.enUzunDize)) }
                ))
                .font(Theme.maniLine(.title3))
                .foregroundColor(Theme.metin)
                .autocorrectionDisabled()
                .submitLabel(i < 3 ? .next : .done)
                .focused($odak, equals: i)
                .onSubmit { odak = i < 3 ? i + 1 : nil }
                .accessibilityLabel("\(i + 1). dize")
                .accessibilityIdentifier("dize\(i + 1)")
                .frame(minHeight: 34)
            }
            // Yazı alanının kendisi dar; satırın tamamı dokununca yazmaya başlar
            .contentShape(Rectangle())
            .onTapGesture { odak = i }

            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    ForEach(0..<ManiOlcusu.heceSayisi, id: \.self) { n in
                        Circle()
                            .fill(n < hece ? (hece > ManiOlcusu.heceSayisi ? Theme.muhur : Theme.altin) : Theme.kenar)
                            .frame(width: 7, height: 7)
                    }
                }
                Text("\(hece)/\(ManiOlcusu.heceSayisi) hece")
                    .monospacedDigit()
                Spacer(minLength: 4)
                kafiyeDurumu(i)
            }
            .font(.caption)
            .foregroundColor(hece > ManiOlcusu.heceSayisi ? Theme.muhur : Theme.ikincil)
            .padding(.leading, 28)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { odak = i }
            .accessibilityElement(children: .combine)

            if odak == i { yardim(i).padding(.leading, 28) }

            if i < 3 { Rectangle().fill(Theme.kenar).frame(height: 1) }
        }
    }

    @ViewBuilder
    private func kafiyeDurumu(_ i: Int) -> some View {
        if i == 1 || i == 3, ManiOlcusu.hece(dizeler[i]) >= ManiOlcusu.heceSayisi, !dizeler[0].isEmpty {
            let uyuyor = ManiOlcusu.kafiyeli(dizeler[0], dizeler[i])
            Label(uyuyor ? "Kafiyeli" : "Kafiye uymuyor", systemImage: uyuyor ? "checkmark" : "xmark")
                .foregroundColor(uyuyor ? Theme.vurgu : Theme.muhur)
        }
    }

    /// Yazılan dizenin heceleri ve ilk dizeyle kafiyeli kelime önerileri
    @ViewBuilder
    private func yardim(_ i: Int) -> some View {
        let dize = dizeler[i]
        if i == 0 && dize.isEmpty {
            Button {
                if let ilk = NiyetService.shared.havuz.filter({ $0.category == store.taslak.kategori.rawValue }).randomElement()?.lines.first {
                    store.taslak.dizeler[0] = ilk.trimmingCharacters(in: .punctuationCharacters)
                }
            } label: {
                Label("Bana bir ilk dize ver", systemImage: "lightbulb")
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundColor(Theme.nazar)
        } else if !dize.isEmpty {
            Text(ManiOlcusu.hecele(dize))
                .font(.caption)
                .foregroundColor(Theme.ikincil)
                .accessibilityHidden(true)
        }
        if i == 1 || i == 3 {
            let liste = oneriler(i)
            if !liste.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(liste, id: \.self) { kelime in
                            Button { ekle(kelime, i) } label: {
                                Text(kelime)
                                    .font(.subheadline.weight(.medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Theme.nazarZemin)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            .foregroundColor(Theme.nazar)
                            .accessibilityLabel("Kafiye önerisi: \(kelime)")
                        }
                    }
                }
            }
        }
    }

    /// Önerinin ekleneceği kısım: dize dolduysa son kelime değişir, dolmadıysa sona eklenir
    private func govde(_ i: Int) -> String {
        let dize = dizeler[i].trimmingCharacters(in: .whitespaces)
        guard ManiOlcusu.hece(dize) >= ManiOlcusu.heceSayisi else { return dize }
        return dize.split(separator: " ").dropLast().joined(separator: " ")
    }

    private func oneriler(_ i: Int) -> [String] {
        guard !ManiOlcusu.tamam(dizeler) else { return [] }
        let kullanilan = Set(dizeler.map(ManiOlcusu.sonKelime))
        return sozluk.oneriler(
            ornek: dizeler[0],
            enCokHece: ManiOlcusu.heceSayisi - ManiOlcusu.hece(govde(i)),
            haric: kullanilan
        )
    }

    private func ekle(_ kelime: String, _ i: Int) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let bas = govde(i)
        store.taslak.dizeler[i] = bas.isEmpty ? kelime.capitalized(with: Locale(identifier: "tr_TR")) : "\(bas) \(kelime)"
    }

    // MARK: - Günün oyunu ve kayıtlı maniler

    private var oyunKarti: some View {
        Button { oyunAcik = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "puzzlepiece")
                    .font(.title2)
                    .foregroundColor(Theme.nazar)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Theme.nazarZemin))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Günün Oyunu")
                        .font(.system(.headline, design: .serif))
                        .foregroundColor(Theme.metin)
                    Text(oyun.bugunkuPuan.map { "Bugün \($0)/\(GununOyunu.soruSayisi) · \(oyun.seri) günlük seri" }
                         ?? "Beş manide eksik dizeyi bul")
                        .font(.subheadline)
                        .foregroundColor(Theme.ikincil)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundColor(Theme.ikincil)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .atolyeKarti()
    }

    private var manilerim: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Manilerim")
                .font(Theme.screenTitle(22))
                .foregroundColor(Theme.metin)
                .accessibilityAddTraits(.isHeader)
            ForEach(store.maniler) { mani in
                VStack(spacing: 8) {
                    ManiListCard(mani: mani, trailingText: "")
                    HStack(spacing: 20) {
                        Button { gonderilecek = mani } label: { Label("Gönder", systemImage: "envelope") }
                        Button { if store.taslak.bos { store.duzenle(mani) } else { duzenlenecek = mani } } label: { Label("Düzenle", systemImage: "pencil") }
                        Spacer()
                        Button { silinecek = mani } label: { Label("Sil", systemImage: "trash") }
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(Theme.vurgu)
                    .padding(.horizontal, 6)
                    .frame(minHeight: 36)
                }
            }
        }
    }
}

extension View {
    func atolyeKarti() -> some View {
        self.padding(16)
            .background(Theme.kart)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.kenar, lineWidth: 1))
    }

    /// iPad'de pencere kısa kalıp düğmeleri aşağıda bırakmasın
    @ViewBuilder
    func genisSayfa() -> some View {
        if #available(iOS 18, *) { presentationSizing(.page) } else { self }
    }
}
