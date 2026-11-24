import AVFoundation
import SwiftUI

/// Maniyi telefonun kendi Türkçe sesiyle okur (internet ve ek ücret gerekmez).
/// Aynı anda tek mani okunur; okunan maninin düğmesi "durdur" olarak görünür.
@MainActor
final class SpeechManager: NSObject, ObservableObject {
    static let shared = SpeechManager()

    /// Şu an okunan maninin dizeleri (hangi kartın düğmesinin "durdur" olacağını belirler)
    @Published private(set) var speakingLines: [String]? = nil

    private let synthesizer = AVSpeechSynthesizer()

    private override init() {
        super.init()
        synthesizer.delegate = self
    }

    func isSpeaking(_ mani: Mani) -> Bool { speakingLines == mani.lines }

    /// Okuyorsa durdurur, okumuyorsa okumaya başlar
    func toggle(_ mani: Mani) {
        if isSpeaking(mani) {
            stop()
        } else {
            speak(mani)
        }
    }

    func speak(_ mani: Mani) {
        stop()
        // Sessiz anahtarı açıkken de okusun; başka bir ses çalıyorsa onu kısar
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)

        // Dizeler arasında kısa bir durak: her dize ayrı söylenir
        for (index, line) in mani.lines.enumerated() {
            let utterance = AVSpeechUtterance(string: line)
            utterance.voice = Self.turkishVoice
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.88
            utterance.postUtteranceDelay = index == mani.lines.count - 1 ? 0 : 0.35
            synthesizer.speak(utterance)
        }
        speakingLines = mani.lines
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        finish()
    }

    private func finish() {
        speakingLines = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    /// Cihazdaki en iyi Türkçe ses (gelişmiş ses yüklüyse o seçilir)
    private static var turkishVoice: AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "tr-TR" }
        return voices.max { $0.quality.rawValue < $1.quality.rawValue }
            ?? AVSpeechSynthesisVoice(language: "tr-TR")
    }
}

extension SpeechManager: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            // Son dize bittiğinde sırada başka dize kalmaz
            if !self.synthesizer.isSpeaking { self.finish() }
        }
    }
}

/// Kartlardaki "sesli oku" düğmesi
struct SpeakButton: View {
    let mani: Mani
    var size: CGFloat = 18
    var frame: CGFloat = 36
    @ObservedObject private var speech = SpeechManager.shared

    var body: some View {
        let speaking = speech.isSpeaking(mani)
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            speech.toggle(mani)
        } label: {
            Image(systemName: speaking ? "stop.circle" : "speaker.wave.2")
                .font(.system(size: size))
                .foregroundColor(speaking ? Theme.muhur : Theme.vurgu)
                .frame(width: frame, height: frame)
                .contentShape(Rectangle())
                .speakingEffect(speaking)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(speaking ? "Okumayı durdur" : "Maniyi sesli oku")
    }
}

private extension View {
    /// Okurken ses dalgası simgesi hareket eder (iOS 17 ve sonrası)
    @ViewBuilder
    func speakingEffect(_ active: Bool) -> some View {
        if #available(iOS 17.0, *) {
            self.symbolEffect(.variableColor.iterative, isActive: active)
        } else {
            self
        }
    }
}
