import SwiftUI
import AVFoundation
import AudioToolbox

/// Tavşanın sandıktan zarf çektiği video sahnesi ve ardından açılan mani kartı
public struct RabbitFortuneStageView: View {
    /// Çekme videosunun süresi (saniye). ContentView, kartı bu süre dolmadan açmaz.
    public static let pullDuration: Double = 2.65
    /// Videoda tavşanın zarfı sandıktan kaldırdığı an (saniye)
    private static let envelopePickedTime: Double = 0.9
    private static let videoAspect: CGFloat = 16.0 / 9.0

    let artworkName: String = "RabbitArtwork"
    let mani: Mani?
    let isPulling: Bool
    let isRevealed: Bool
    let selectedCategory: NiyetCategory
    let onFavoriteToggle: () -> Void
    let isFavorite: Bool
    /// Kartın paylaş düğmesi için metin ve (hazırsa) kart görseli
    let shareText: String
    let shareImage: UIImage?
    /// "Uygunsuz mu? Bildir" (yalnızca yapay zekâ manilerinde)
    let onReport: () -> Void
    /// Sahne için ekranda kalan yükseklik. Kart açılınca video bu alana göre küçülür,
    /// böylece 4 dize her cihazda ve yazı boyutunda kaydırmadan görünür.
    var availableHeight: CGFloat = 0
    /// Beklerken videonun altındaki başlık ve açıklama
    var idleCaption = ("Tavşan sandığın başında bekliyor", "Gönlünden bir niyet tut, sonra zarfı çektir")
    
    @StateObject private var video = RabbitVideoController()
    
    // Animasyon durumları
    @State private var cardSlideOut: CGFloat = 80.0
    @State private var cardOpacity: Double = 0.0
    @State private var sealScale: CGFloat = 0.0
    @State private var stagePhase: AnimationPhase = .idle
    @State private var runID: Int = 0
    /// Açılan kartın (yapay zekâ notu dahil) ölçülen yüksekliği
    @State private var cardHeight: CGFloat = 0
    /// Bekleme yazısının ölçülen yüksekliği
    @State private var captionHeight: CGFloat = 0

    /// iPad gibi geniş ekranlarda tavşan daha büyük gösterilir
    @Environment(\.horizontalSizeClass) private var sizeClass
    private var isWide: Bool { sizeClass == .regular }

    private static let idleVideoMin: CGFloat = 120
    private var idleVideoMax: CGFloat { isWide ? 360 : 230 }

    /// Beklerken videoya kalan yükseklik: yazı alanı her zaman tam görünür
    private var idleVideoHeight: CGFloat {
        guard availableHeight > 0, captionHeight > 0 else { return idleVideoMax }
        return min(idleVideoMax, max(Self.idleVideoMin, availableHeight - captionHeight - 4))
    }

    private static let cardOverlap: CGFloat = 28
    private var revealedVideoMax: CGFloat { isWide ? 300 : 190 }
    private static let revealedVideoMin: CGFloat = 80

    /// Kart açıkken videoya kalan yükseklik; yer çok darsa video gizlenir (0)
    private var revealedVideoHeight: CGFloat {
        guard availableHeight > 0, cardHeight > 0 else { return revealedVideoMax }
        let room = availableHeight - cardHeight + Self.cardOverlap - 8
        if room < Self.revealedVideoMin { return 0 }
        return min(revealedVideoMax, room)
    }

    public enum AnimationPhase {
        case idle            // Tavşan sandığın başında bekliyor (videonun ilk karesi)
        case dipping         // Tavşan sandığı karıştırıyor
        case pullingUp       // Tavşan zarfı çekti, gösteriyor
        case cardOpened      // Mani kartı açıldı
    }

    private var phaseCaption: String {
        switch stagePhase {
        case .dipping: return "Tavşan sandığı karıştırıyor…"
        case .pullingUp: return "Bir zarf çekti!"
        case .idle, .cardOpened: return ""
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            // 1. ÜST ALAN: TAVŞAN VİDEOSU
            stageTopView
            
            // 2. ALT ALAN: AÇILAN NİYET KARTI (videonun altına hafifçe biner)
            if isRevealed, let currentMani = mani {
                VStack(spacing: 10) {
                    openedCardView(mani: currentMani)
                    if currentMani.source == "ai" {
                        aiNoteView
                    }
                }
                .padding(.horizontal, 12)
                .background(GeometryReader { geo in
                    Color.clear.preference(key: CardHeightKey.self, value: geo.size.height)
                })
                .onPreferenceChange(CardHeightKey.self) { cardHeight = $0 }
                .padding(.top, revealedVideoHeight > 0 ? -Self.cardOverlap : 0)
                .offset(y: cardSlideOut)
                .opacity(cardOpacity)
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.85).combined(with: .opacity),
                    removal: .opacity
                ))
            } else {
                captionAreaView
            }
        }
        .onChange(of: isPulling) { pulling in
            if pulling {
                startPullingSequence()
            }
        }
        .onChange(of: isRevealed) { revealed in
            if revealed {
                revealCard()
            } else if !isPulling {
                runID += 1
                resetToIdle()
                video.rewind()
            }
        }
    }

    /// Yapay zekâ manisinin altındaki not ve bildirme bağlantısı (App Store 1.2 / 4.7 gereği)
    private var aiNoteView: some View {
        // Büyük yazı boyutunda tek satıra sığmazsa iki satıra iner
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { aiNoteText; aiNoteButton }
            VStack(spacing: 2) { aiNoteText; aiNoteButton }
        }
        .font(.caption)
        .multilineTextAlignment(.center)
    }

    private var aiNoteText: some View {
        Text("Bu mani yapay zekâ ile yazıldı.")
            .foregroundColor(Theme.ikincil)
    }

    private var aiNoteButton: some View {
        Button("Uygunsuz mu? Bildir", action: onReport)
            .fontWeight(.semibold)
            .foregroundColor(Theme.nazar)
    }

    // MARK: - Sahne: Tavşan Videosu
    private var stageTopView: some View {
        Group {
            if video.player != nil {
                ZStack {
                    // Video ilk karesini çizene kadar altta aynı kare durur
                    Image("RabbitPoster")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                    RabbitVideoLayerView(player: video.player)
                }
                    .aspectRatio(Self.videoAspect, contentMode: .fit)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Sandıktan niyet zarfı çeken tavşan")
                    .mask {
                        RoundedRectangle(cornerRadius: 24)
                            .padding(6)
                            .blur(radius: 6)
                    }
            } else {
                // Video pakette bulunamazsa sabit tavşan resmi gösterilir
                Image(artworkName)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(Color(red: 0.78, green: 0.68, blue: 0.55), lineWidth: 3)
                    )
                    .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
                    .accessibilityLabel("Tavşan Niyeti")
            }
        }
        .frame(height: isRevealed ? revealedVideoHeight : idleVideoHeight)
        .opacity(isRevealed && revealedVideoHeight == 0 ? 0 : 1)
        .clipped()
        .frame(maxWidth: .infinity)
        .animation(.spring(response: 0.5, dampingFraction: 0.75), value: isRevealed)
    }

    // Çekme sırasında ve başlangıçta kartın yerinde duran yazı alanı
    private var captionAreaView: some View {
        VStack(spacing: 6) {
            if isPulling {
                Text(phaseCaption)
                    .font(.system(.title3, design: .serif).weight(.medium))
                    .foregroundColor(Theme.metin)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .id(stagePhase)
                    .transition(.opacity)
            } else {
                Text(idleCaption.0)
                    .font(.system(.title3, design: .serif).weight(.medium))
                    .foregroundColor(Theme.metin)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                
                Text(idleCaption.1)
                    .font(.system(.subheadline, design: .serif).italic())
                    .foregroundColor(Theme.ikincil)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(minHeight: 56, alignment: .top)
        .padding(.top, 20)
        .background(GeometryReader { geo in
            Color.clear.preference(key: CaptionHeightKey.self, value: geo.size.height)
        })
        .onPreferenceChange(CaptionHeightKey.self) { captionHeight = $0 }
        .animation(.easeInOut(duration: 0.2), value: stagePhase)
    }
    
    // MARK: - Açılmış Niyet Kartı
    private func openedCardView(mani: Mani) -> some View {
        let isAI = mani.source == "ai"
        return VStack(spacing: 14) {
            // Üst satır: kategori, kaynak, paylaş, favori
            HStack(spacing: 6) {
                TagChip(icon: selectedCategory.icon, title: selectedCategory.title)
                if isAI {
                    TagChip(icon: "sparkles", title: "Özel Kısmet", foreground: Theme.nazar, background: Theme.nazarZemin)
                } else if mani.source == "user" {
                    TagChip(icon: "pencil", title: "Senin manin")
                } else {
                    TagChip(icon: "book.closed", title: "Sandıktan")
                }
                
                Spacer(minLength: 4)

                SpeakButton(mani: mani)

                shareButton
                
                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    onFavoriteToggle()
                } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 19))
                        .foregroundColor(isFavorite ? Theme.muhur : Theme.vurgu)
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isFavorite ? "Favorilerden çıkar" : "Favorilere ekle")
            }
            
            OrnamentDivider()
            
            // 4 dizelik mani
            VStack(spacing: 6) {
                ForEach(Array(mani.lines.enumerated()), id: \.offset) { _, line in
                    // Her dize tek satırda kalır; sığmazsa yazı biraz küçülür
                    Text(line)
                        .font(Theme.maniLine())
                        .foregroundColor(Theme.metin)
                        .multilineTextAlignment(.center)
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                }
            }
            .padding(.vertical, 6)
            .accessibilityElement(children: .combine)
            
            OrnamentDivider()
                .scaleEffect(x: sealScale, y: 1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Theme.kart)
                .shadow(color: Theme.vurgu.opacity(0.18), radius: 12, y: 6)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(isAI ? Theme.nazar : Theme.kenar, lineWidth: isAI ? 1.5 : 1)
        )
    }

    @ViewBuilder
    private var shareButton: some View {
        let icon = Image(systemName: "square.and.arrow.up")
            .font(.system(size: 18))
            .foregroundColor(Theme.vurgu)
            .frame(width: 36, height: 36)
            .contentShape(Rectangle())
        if let shareImage {
            ShareLink(
                item: Image(uiImage: shareImage),
                message: Text(shareText),
                preview: SharePreview("Tavşan Niyeti", image: Image(uiImage: shareImage))
            ) { icon }
            .accessibilityLabel("Maniyi paylaş")
        } else {
            ShareLink(item: shareText) { icon }
                .accessibilityLabel("Maniyi paylaş")
        }
    }
    
    // MARK: - Niyet Çekme Akışı (video + haptik + ses)
    private func startPullingSequence() {
        SpeechManager.shared.stop()
        let id = runID + 1
        runID = id
        resetToIdle()
        
        // 1. AŞAMA: Video baştan oynar, tavşan sandığı karıştırır
        stagePhase = .dipping
        video.playFromStart()
        AudioServicesPlaySystemSound(1104) // Kağıt tıkırtısı
        let softHaptic = UIImpactFeedbackGenerator(style: .soft)
        softHaptic.impactOccurred()
        
        // 2. AŞAMA: Tavşan zarfı sandıktan çekti
        after(Self.envelopePickedTime, run: id) {
            stagePhase = .pullingUp
            let rigidHaptic = UIImpactFeedbackGenerator(style: .rigid)
            rigidHaptic.impactOccurred()
            AudioServicesPlaySystemSound(1105) // Hafif hışırtı
        }
        
        // 3. AŞAMA: Kart, ContentView isRevealed = true yaptığında revealCard() ile açılır.
        // Niyet geç gelirse video son karede (tavşan zarfı tutarken) bekler.
    }

    // Video son karede durur, mani kartı süzülerek açılır
    private func revealCard() {
        stagePhase = .cardOpened
        let successHaptic = UINotificationFeedbackGenerator()
        successHaptic.notificationOccurred(.success)
        AudioServicesPlaySystemSound(1057) // 'Tink' müjde çanı
        
        withAnimation(.spring(response: 0.6, dampingFraction: 0.75)) {
            cardSlideOut = 0.0
            cardOpacity = 1.0
        }
        
        withAnimation(.spring(response: 0.4, dampingFraction: 0.5).delay(0.2)) {
            sealScale = 1.0
        }
    }

    private func after(_ delay: Double, run id: Int, _ block: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard id == runID else { return }
            block()
        }
    }
    
    private func resetToIdle() {
        stagePhase = .idle
        cardSlideOut = 80.0
        cardOpacity = 0.0
        sealScale = 0.0
    }
}

// MARK: - Tavşan Videosu Oynatıcısı

/// Paketteki `tavsan_cekme.mp4` dosyasını sessiz oynatır; bitince son karede durur.
private final class RabbitVideoController: ObservableObject {
    let player: AVPlayer?
    private var statusObservation: NSKeyValueObservation?

    init() {
        if let url = Bundle.main.url(forResource: "tavsan_cekme", withExtension: "mp4") {
            let newPlayer = AVPlayer(url: url)
            newPlayer.isMuted = true
            newPlayer.actionAtItemEnd = .pause
            newPlayer.allowsExternalPlayback = false
            newPlayer.preventsDisplaySleepDuringVideoPlayback = false
            player = newPlayer
            // Video hazır olunca ilk kareyi çizdir (oynatmadan önce sahne boş kalmasın)
            statusObservation = newPlayer.currentItem?.observe(\.status, options: [.initial, .new]) { item, _ in
                guard item.status == .readyToPlay else { return }
                DispatchQueue.main.async {
                    if newPlayer.rate == 0 {
                        newPlayer.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero)
                    }
                }
            }
        } else {
            player = nil
        }
    }

    func playFromStart() {
        guard let player = player else { return }
        player.pause()
        player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero) { _ in
            player.play()
        }
    }

    func rewind() {
        guard let player = player else { return }
        player.pause()
        player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero)
    }
}

/// AVPlayerLayer'ı SwiftUI içinde, oynatma kontrolleri olmadan gösterir
private struct RabbitVideoLayerView: UIViewRepresentable {
    let player: AVPlayer?

    func makeUIView(context: Context) -> RabbitPlayerContainerView {
        let view = RabbitPlayerContainerView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        view.playerLayer.videoGravity = .resizeAspect
        view.playerLayer.player = player
        return view
    }

    func updateUIView(_ uiView: RabbitPlayerContainerView, context: Context) {
        if uiView.playerLayer.player !== player {
            uiView.playerLayer.player = player
        }
    }
}

private final class RabbitPlayerContainerView: UIView {
    override class var layerClass: AnyClass {
        AVPlayerLayer.self
    }

    var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }
}

private struct CardHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct CaptionHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}
