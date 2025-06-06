import SwiftUI

struct LoadingView: View {
    @State private var isAnimating = false
    @State private var opacity: Double = 0.0
    
    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                AppColors.progressForeground,
                                AppColors.primary
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 10, height: 10)
                    .scaleEffect(isAnimating ? 1.2 : 0.6)
                    .opacity(isAnimating ? 1.0 : 0.3)
                    .animation(
                        Animation.easeInOut(duration: 0.8)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.2),
                        value: isAnimating
                    )
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppColors.loadingBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(AppColors.borderSubtle, lineWidth: 1)
                )
                .shadow(color: AppColors.shadowMedium, radius: 8, x: 0, y: 2)
        )
        .opacity(opacity)
        .scaleEffect(opacity)
        .onAppear {
            withAnimation(.easeOut(duration: 0.3)) {
                opacity = 1.0
            }
            withAnimation(.easeInOut(duration: 0.4).delay(0.1)) {
                isAnimating = true
            }
        }
        .onDisappear {
            withAnimation(.easeIn(duration: 0.2)) {
                opacity = 0.0
                isAnimating = false
            }
        }
    }
}

// MARK: - Conversation Loading View
struct ConversationLoadingView: View {
    @State private var isAnimating = false
    @State private var opacity: Double = 0.0
    @State private var rotationAngle: Double = 0.0
    
    var body: some View {
        VStack(spacing: 16) {
            // Animated loading circle with enhanced gradient
            ZStack {
                // Background circle
                Circle()
                    .stroke(AppColors.progressBackground, lineWidth: 3)
                    .frame(width: 40, height: 40)
                
                // Animated gradient circle
                Circle()
                    .stroke(
                        AngularGradient(
                            gradient: Gradient(colors: [
                                AppColors.brandAccent.opacity(0.2),
                                AppColors.progressForeground,
                                AppColors.primary,
                                AppColors.brandSecondary,
                                AppColors.brandAccent.opacity(0.2)
                            ]),
                            center: .center
                        ),
                        lineWidth: 3
                    )
                    .frame(width: 40, height: 40)
                    .rotationEffect(.degrees(rotationAngle))
                
                // Center dot with gradient
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                AppColors.progressForeground,
                                AppColors.primary.opacity(0.8)
                            ],
                            center: .center,
                            startRadius: 1,
                            endRadius: 4
                        )
                    )
                    .frame(width: 8, height: 8)
                    .scaleEffect(isAnimating ? 1.2 : 0.8)
                    .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: isAnimating)
            }
            
            // Loading text with animated dots
            HStack(spacing: 2) {
                Text("Loading conversation")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(AppColors.secondaryText)
                
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { index in
                        Text(".")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(AppColors.progressForeground)
                            .opacity(isAnimating ? 1.0 : 0.3)
                            .animation(
                                Animation.easeInOut(duration: 0.6)
                                    .repeatForever(autoreverses: true)
                                    .delay(Double(index) * 0.2),
                                value: isAnimating
                            )
                    }
                }
            }
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 24)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(AppColors.loadingBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    AppColors.borderHighlight.opacity(0.3),
                                    AppColors.border,
                                    AppColors.borderHighlight.opacity(0.3)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(color: AppColors.shadowMedium, radius: 12, x: 0, y: 4)
        )
        .opacity(opacity)
        .scaleEffect(opacity * 0.2 + 0.8)
        .onAppear {
            withAnimation(.easeOut(duration: 0.4)) {
                opacity = 1.0
            }
            withAnimation(.easeInOut(duration: 0.5).delay(0.1)) {
                isAnimating = true
            }
            withAnimation(.linear(duration: 2.0).repeatForever(autoreverses: false)) {
                rotationAngle = 360
            }
        }
        .onDisappear {
            withAnimation(.easeIn(duration: 0.3)) {
                opacity = 0.0
                isAnimating = false
            }
        }
    }
}

#Preview("LoadingView", traits: .sizeThatFitsLayout) {
    LoadingView()
        .padding()
}

#Preview("ConversationLoadingView", traits: .sizeThatFitsLayout) {
    ConversationLoadingView()
        .padding()
}
