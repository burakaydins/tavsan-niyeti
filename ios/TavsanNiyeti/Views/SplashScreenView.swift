import SwiftUI

public struct SplashScreenView: View {
    @State private var scale: CGFloat = 0.7
    @State private var opacity: Double = 0.0
    @State private var textOffset: CGFloat = 15
    @State private var glowOpacity: Double = 0.0
    
    public init() {}
    
    public var body: some View {
        ZStack {
            // Nostaljik Parşömen Arka Plan
            LinearGradient(
                colors: [
                    Color(red: 0.98, green: 0.96, blue: 0.92),
                    Color(red: 0.93, green: 0.89, blue: 0.82),
                    Color(red: 0.90, green: 0.85, blue: 0.77)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Spacer()
                
                // Merkez Logo ve Hareketli Halka
                ZStack {
                    // Dış Işıma
                    Circle()
                        .fill(Color(red: 0.85, green: 0.65, blue: 0.45).opacity(glowOpacity))
                        .frame(width: 170, height: 170)
                        .blur(radius: 20)
                    
                    // Ahşap Çerçeve
                    Circle()
                        .stroke(Color(red: 0.78, green: 0.68, blue: 0.55), lineWidth: 4)
                        .frame(width: 150, height: 150)
                    
                    Circle()
                        .fill(Color.white.opacity(0.92))
                        .frame(width: 138, height: 138)
                        .shadow(color: .black.opacity(0.12), radius: 10, y: 5)
                    
                    // Kırmızı Zarf
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color(red: 0.88, green: 0.38, blue: 0.30))
                        .frame(width: 55, height: 38)
                        .rotationEffect(.degrees(12))
                        .offset(x: 22, y: -16)
                        .shadow(radius: 2)
                    
                    // Tavşan
                    Text("🐇")
                        .font(.system(size: 72))
                        .offset(y: 4)
                }
                .scaleEffect(scale)
                .opacity(opacity)
                
                // Başlık ve Alt Başlık
                VStack(spacing: 8) {
                    Text("TAVŞAN NİYETİ")
                        .font(.system(size: 26, weight: .bold, design: .serif))
                        .tracking(3)
                        .foregroundColor(Color(red: 0.35, green: 0.22, blue: 0.15))
                    
                    HStack(spacing: 6) {
                        Rectangle().frame(width: 25, height: 1).foregroundColor(Color(red: 0.75, green: 0.65, blue: 0.52))
                        Text("Kısmetine İnat Etme, Sabret")
                            .font(.system(size: 13, design: .serif))
                            .foregroundColor(Color(red: 0.50, green: 0.38, blue: 0.28))
                        Rectangle().frame(width: 25, height: 1).foregroundColor(Color(red: 0.75, green: 0.65, blue: 0.52))
                    }
                }
                .offset(y: textOffset)
                .opacity(opacity)
                
                Spacer()
                
                // Alt Telif & Yıl
                Text("Geleneksel Sokak Falı • 1923")
                    .font(.system(size: 11, design: .serif))
                    .foregroundColor(Color(red: 0.60, green: 0.50, blue: 0.40))
                    .padding(.bottom, 24)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.65)) {
                scale = 1.0
                opacity = 1.0
                textOffset = 0
            }
            withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                glowOpacity = 0.35
            }
        }
    }
}
