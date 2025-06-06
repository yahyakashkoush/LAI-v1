import SwiftUI
import Combine

struct SplashView: View {
    @State private var logoScale: CGFloat = 0.5
    @State private var logoOpacity: Double = 0.0
    @State private var starsOpacity: Double = 0.0
    @State private var rotation: Double = 0.0
    @State private var galaxyRotation: Double = 0.0
    @State private var nebulaOpacity: Double = 0.0
    @State private var pulsarScale: CGFloat = 1.0
    @State private var orbitalOffset: CGSize = .zero
    @State private var showPlanets = false
    
    @AppStorage("darkMode") private var darkMode = true
    
    var body: some View {
        ZStack {
            // Deep space background
            LinearGradient(
                colors: [
                    Color.black,
                    Color(hex: "0D1B2A"),
                    Color(hex: "1B263B"),
                    Color(hex: "0D1B2A"),
                    Color.black
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            // Distant galaxy background
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.purple.opacity(0.3),
                            Color.blue.opacity(0.2),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 50,
                        endRadius: 200
                    )
                )
                .frame(width: 400, height: 400)
                .rotationEffect(.degrees(galaxyRotation))
                .opacity(nebulaOpacity)
                .position(x: UIScreen.main.bounds.width * 0.8, y: UIScreen.main.bounds.height * 0.3)
            
            // Nebula cloud
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.cyan.opacity(0.4),
                            Color.purple.opacity(0.3),
                            Color.pink.opacity(0.2),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 30,
                        endRadius: 150
                    )
                )
                .frame(width: 300, height: 300)
                .rotationEffect(.degrees(-galaxyRotation * 0.5))
                .opacity(nebulaOpacity * 0.7)
                .position(x: UIScreen.main.bounds.width * 0.2, y: UIScreen.main.bounds.height * 0.7)
            
            // Twinkling stars
            ForEach(0..<80, id: \.self) { index in
                let size = CGFloat.random(in: 0.5...2.5)
                let opacity = Double.random(in: 0.3...0.9)
                
                Circle()
                    .fill(Color.white)
                    .frame(width: size, height: size)
                    .opacity(starsOpacity * opacity)
                    .position(
                        x: CGFloat.random(in: 0...UIScreen.main.bounds.width),
                        y: CGFloat.random(in: 0...UIScreen.main.bounds.height)
                    )
                    .scaleEffect(
                        index % 3 == 0 ? pulsarScale : 1.0
                    )
                    .animation(
                        .easeInOut(duration: Double.random(in: 1.5...3.0))
                        .repeatForever(autoreverses: true)
                        .delay(Double.random(in: 0...2.0)),
                        value: pulsarScale
                    )
            }
            
            // Shooting stars
            ForEach(0..<3, id: \.self) { _ in
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [Color.white, Color.clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 40, height: 1)
                    .opacity(starsOpacity * 0.8)
                    .position(
                        x: CGFloat.random(in: 100...UIScreen.main.bounds.width - 100),
                        y: CGFloat.random(in: 100...UIScreen.main.bounds.height - 100)
                    )
                    .rotationEffect(.degrees(-30))
                    .animation(
                        .linear(duration: 2.0)
                        .repeatForever(autoreverses: false)
                        .delay(Double.random(in: 1...4)),
                        value: starsOpacity
                    )
            }
            
            // Orbiting planets
            if showPlanets {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    [Color.orange, Color.red][index % 2],
                                    [Color.red, Color.purple][index % 2]
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: CGFloat(8 - index * 2), height: CGFloat(8 - index * 2))
                        .offset(
                            x: CGFloat(60 + index * 20) * cos(rotation * 0.5 + Double(index) * 2),
                            y: CGFloat(60 + index * 20) * sin(rotation * 0.5 + Double(index) * 2)
                        )
                        .opacity(logoOpacity)
                }
            }
            
            // Main AI Logo with cosmic glow
            VStack(spacing: 30) {
                ZStack {
                    // Outer glow
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.purple.opacity(0.6),
                                    Color.blue.opacity(0.4),
                                    Color.cyan.opacity(0.2),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 20,
                                endRadius: 80
                            )
                        )
                        .frame(width: 160, height: 160)
                        .opacity(logoOpacity)
                        .scaleEffect(pulsarScale)
                    
                    // AI Brain symbol with cosmic styling
                    Image(systemName: "brain.head.profile")
                        .font(.system(size: 80, weight: .thin))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    Color.cyan,
                                    Color.purple,
                                    Color.pink,
                                    Color.blue
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .shadow(color: Color.cyan.opacity(0.8), radius: 15)
                        .shadow(color: Color.purple.opacity(0.6), radius: 25)
                        .rotationEffect(.degrees(rotation * 0.1))
                        .scaleEffect(logoScale)
                        .opacity(logoOpacity)
                    
                    // Inner sparkle effect
                    ForEach(0..<8, id: \.self) { index in
                        Circle()
                            .fill(Color.white)
                            .frame(width: 3, height: 3)
                            .offset(
                                x: 35 * cos(Double(index) * .pi / 4 + rotation * 0.02),
                                y: 35 * sin(Double(index) * .pi / 4 + rotation * 0.02)
                            )
                            .opacity(logoOpacity * 0.8)
                            .scaleEffect(pulsarScale * 0.5)
                    }
                }
                
                // LAI Text with cosmic styling
                VStack(spacing: 8) {
                    Text("LAI")
                        .font(.system(size: 48, weight: .ultraLight, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    Color.white,
                                    Color.cyan,
                                    Color.purple,
                                    Color.white
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .shadow(color: Color.cyan.opacity(0.8), radius: 10)
                        .opacity(logoOpacity)
                        .scaleEffect(logoScale)
                    
                    Text("Cosmic Intelligence")
                        .font(.system(size: 14, weight: .light, design: .rounded))
                        .foregroundColor(Color.white.opacity(0.7))
                        .tracking(2)
                        .opacity(logoOpacity * 0.8)
                        .scaleEffect(logoScale * 0.95)
                }
            }
            .offset(orbitalOffset)
        }
        .onAppear {
            startCosmicAnimation()
        }
    }
    
    private func startCosmicAnimation() {
        // Initial appearance
        withAnimation(.easeOut(duration: 1.5)) {
            logoScale = 1.0
            logoOpacity = 1.0
            starsOpacity = 1.0
        }
        
        // Nebula fade in
        withAnimation(.easeInOut(duration: 2.0).delay(0.5)) {
            nebulaOpacity = 1.0
        }
        
        // Planet appearance
        withAnimation(.easeInOut(duration: 1.0).delay(1.0)) {
            showPlanets = true
        }
        
        // Continuous rotation animations
        withAnimation(.linear(duration: 20.0).repeatForever(autoreverses: false)) {
            rotation = 360
        }
        
        withAnimation(.linear(duration: 30.0).repeatForever(autoreverses: false)) {
            galaxyRotation = 360
        }
        
        // Pulsing effect
        withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) {
            pulsarScale = 1.2
        }
        
        // Subtle floating effect
        withAnimation(.easeInOut(duration: 4.0).repeatForever(autoreverses: true).delay(1.5)) {
            orbitalOffset = CGSize(width: 0, height: -10)
        }
    }
}

#Preview {
    SplashView()
}