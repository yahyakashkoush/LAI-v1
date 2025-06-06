import SwiftUI

// Extension for using hex colors with better error handling
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 120, 120, 120) // Fallback gray
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
    
    // Create color with opacity
    func withOpacity(_ opacity: Double) -> Color {
        self.opacity(opacity)
    }
    
    // Lighten color for accessibility
    func lighter(by percentage: Double = 0.2) -> Color {
        return self.opacity(1.0 - percentage)
    }
    
    // Darken color for accessibility
    func darker(by percentage: Double = 0.2) -> Color {
        return Color.black.opacity(percentage)
    }
}

// Enhanced Color definitions for the app with accessibility and feedback states
struct AppColors {
    @AppStorage("darkMode") static var isDarkMode: Bool = true
    
    // MARK: - Primary Brand Colors
    static let brandPrimary = Color(hex: "9D4EDD")      // Rich purple
    static let brandSecondary = Color(hex: "6A0DAD")    // Deep purple
    static let brandAccent = Color(hex: "BB86FC")       // Light purple
    static let brandHighlight = Color(hex: "E0AAFF")    // Very light purple
    
    // MARK: - Background Colors (Dynamic)
    static var background: Color {
        isDarkMode ? Color(hex: "0F0F1A") : Color(hex: "FFFFFF")
    }
    
    static var secondaryBackground: Color {
        isDarkMode ? Color(hex: "1E1E2E") : Color(hex: "F8F9FA")
    }
    
    static var tertiaryBackground: Color {
        isDarkMode ? Color(hex: "2A2A3C") : Color(hex: "F0F0F5")
    }
    
    // MARK: - Surface Colors (Dynamic)
    static var surface: Color {
        isDarkMode ? Color(hex: "2A2A3C") : Color(hex: "FFFFFF")
    }
    
    static var surfaceElevated: Color {
        isDarkMode ? Color(hex: "3A3A4C") : Color(hex: "F8F9FA")
    }
    
    static var surfaceHighlight: Color {
        isDarkMode ? Color(hex: "4A4A5C") : Color(hex: "E8E9EA")
    }
    
    // MARK: - Text Colors (Dynamic with high contrast)
    static var primaryText: Color {
        isDarkMode ? Color(hex: "FFFFFF") : Color(hex: "1D1D1F")
    }
    
    static var secondaryText: Color {
        isDarkMode ? Color(hex: "B8B8C8") : Color(hex: "48484A")
    }
    
    static var tertiaryText: Color {
        isDarkMode ? Color(hex: "8B8B9B") : Color(hex: "6D6D70")
    }
    
    static var placeholderText: Color {
        isDarkMode ? Color(hex: "6C6C7C") : Color(hex: "8E8E93")
    }
    
    // MARK: - Chat Bubble Colors (Enhanced contrast)
    static var userBubble: Color {
        isDarkMode ? Color(hex: "9D4EDD") : Color(hex: "007AFF")
    }
    
    static var botBubble: Color {
        isDarkMode ? Color(hex: "2A2A3C") : Color(hex: "F2F2F7")
    }
    
    static var systemBubble: Color {
        isDarkMode ? Color(hex: "4A4A5C") : Color(hex: "D1D1D6")
    }
    
    // MARK: - Interactive Element Colors
    static var primary: Color {
        brandPrimary
    }
    
    static var primaryPressed: Color {
        isDarkMode ? Color(hex: "8A3BC7") : Color(hex: "6A0DAD")
    }
    
    static var primaryDisabled: Color {
        isDarkMode ? Color(hex: "4A2A5C") : Color(hex: "C7C7CC")
    }
    
    // MARK: - Button States
    static var buttonPrimary: Color {
        brandPrimary
    }
    
    static var buttonPrimaryHover: Color {
        Color(hex: "B35EF0")
    }
    
    static var buttonPrimaryPressed: Color {
        Color(hex: "8A3BC7")
    }
    
    static var buttonPrimaryDisabled: Color {
        isDarkMode ? Color(hex: "4A2A5C") : Color(hex: "D1D1D6")
    }
    
    static var buttonSecondary: Color {
        isDarkMode ? Color(hex: "3A3A4C") : Color(hex: "E5E5EA")
    }
    
    static var buttonSecondaryHover: Color {
        isDarkMode ? Color(hex: "4A4A5C") : Color(hex: "D1D1D6")
    }
    
    static var buttonSecondaryPressed: Color {
        isDarkMode ? Color(hex: "5A5A6C") : Color(hex: "C7C7CC")
    }
    
    // MARK: - Input Field Colors
    static var inputBackground: Color {
        isDarkMode ? Color(hex: "2A2A3C") : Color(hex: "F8F9FA")
    }
    
    static var inputBorder: Color {
        isDarkMode ? Color(hex: "4A4A5C") : Color(hex: "C7C7CC")
    }
    
    static var inputBorderFocused: Color {
        brandPrimary
    }
    
    static var inputBorderError: Color {
        Color(hex: "FF453A")
    }
    
    // MARK: - Status Colors (Accessibility compliant)
    static let success = Color(hex: "30D158")           // Green
    static let successBackground = Color(hex: "1F4A2C") // Dark green bg
    
    static let warning = Color(hex: "FF9F0A")           // Orange
    static let warningBackground = Color(hex: "4A3B1F") // Dark orange bg
    
    static let error = Color(hex: "FF453A")             // Red
    static let errorBackground = Color(hex: "4A1F1F")   // Dark red bg
    
    static let info = Color(hex: "007AFF")              // Blue
    static let infoBackground = Color(hex: "1F2A4A")    // Dark blue bg
    
    // MARK: - Overlay Colors
    static var overlay: Color {
        Color.black.opacity(0.5)
    }
    
    static var overlayLight: Color {
        Color.black.opacity(0.3)
    }
    
    static var overlayHeavy: Color {
        Color.black.opacity(0.7)
    }
    
    // MARK: - Border Colors
    static var border: Color {
        isDarkMode ? Color(hex: "3A3A4C") : Color(hex: "D1D1D6")
    }
    
    static var borderHighlight: Color {
        brandPrimary.opacity(0.5)
    }
    
    static var borderSubtle: Color {
        isDarkMode ? Color(hex: "2A2A3C") : Color(hex: "E5E5EA")
    }
    
    // MARK: - Loading and Progress Colors
    static var loadingBackground: Color {
        isDarkMode ? Color(hex: "2A2A3C") : Color(hex: "F2F2F7")
    }
    
    static var progressBackground: Color {
        isDarkMode ? Color(hex: "3A3A4C") : Color(hex: "E5E5EA")
    }
    
    static var progressForeground: Color {
        brandPrimary
    }
    
    // MARK: - Shadow Colors
    static var shadowLight: Color {
        Color.black.opacity(0.1)
    }
    
    static var shadowMedium: Color {
        Color.black.opacity(0.2)
    }
    
    static var shadowHeavy: Color {
        Color.black.opacity(0.4)
    }
    
    // MARK: - Semantic Colors for Chat
    static var replyIndicator: Color {
        brandAccent
    }
    
    static var editIndicator: Color {
        Color(hex: "FF9F0A")
    }
    
    static var deleteIndicator: Color {
        Color(hex: "FF453A")
    }
    
    static var typingIndicator: Color {
        isDarkMode ? Color(hex: "6C6C7C") : Color(hex: "8E8E93")
    }
    
    // MARK: - Image and Media Colors
    static var imageOverlay: Color {
        Color.black.opacity(0.3)
    }
    
    static var imagePlaceholder: Color {
        isDarkMode ? Color(hex: "3A3A4C") : Color(hex: "F2F2F7")
    }
    
    // MARK: - Fixed Legacy Colors (for compatibility)
    static let darkBackground = Color(hex: "1E1E2E")
    static let lightBackground = Color(hex: "F5F5F7")
    static let darkText = Color.white
    static let lightText = Color.black
    static let aiBubble = Color(hex: "8B3F97")
    static let sendButton = Color(hex: "8C6BFF")
    
    // MARK: - Accessibility Helpers
    
    /// Returns a color with sufficient contrast for text
    static func textColor(on backgroundColor: Color) -> Color {
        // This is a simplified implementation
        // In a real app, you'd calculate actual contrast ratios
        return isDarkMode ? primaryText : Color.black
    }
    
    /// Returns appropriate focus ring color
    static var focusRing: Color {
        brandPrimary
    }
    
    /// High contrast mode colors
    static var highContrastText: Color {
        isDarkMode ? Color.white : Color.black
    }
    
    static var highContrastBackground: Color {
        isDarkMode ? Color.black : Color.white
    }
    
    // MARK: - Animation Colors
    static var fadeInStart: Color {
        Color.clear
    }
    
    static var fadeInEnd: Color {
        primaryText
    }
    
    // MARK: - Gradient Definitions
    static var primaryGradient: LinearGradient {
        LinearGradient(
            colors: [brandPrimary, brandSecondary],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    static var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [background, secondaryBackground],
            startPoint: .top,
            endPoint: .bottom
        )
    }
    
    static var buttonGradient: LinearGradient {
        LinearGradient(
            colors: [buttonPrimary, buttonPrimaryPressed],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

// MARK: - Color Extensions for Better UX
extension AppColors {
    
    /// Get color for message bubble based on sender and state
    static func messageBubbleColor(isUser: Bool, isSelected: Bool = false, isEditing: Bool = false) -> Color {
        if isEditing {
            return editIndicator.opacity(0.3)
        }
        
        if isSelected {
            return isUser ? userBubble.opacity(0.8) : botBubble.opacity(0.8)
        }
        
        return isUser ? userBubble : botBubble
    }
    
    /// Get text color for message based on bubble color
    static func messageTextColor(isUser: Bool) -> Color {
        return isUser ? Color.white : primaryText
    }
    
    /// Get status color with appropriate background
    static func statusColor(for status: String) -> (foreground: Color, background: Color) {
        switch status.lowercased() {
        case "success", "completed", "sent":
            return (success, successBackground)
        case "warning", "pending":
            return (warning, warningBackground)
        case "error", "failed":
            return (error, errorBackground)
        case "info", "processing":
            return (info, infoBackground)
        default:
            return (primaryText, surface)
        }
    }
    
    /// Get button color based on style and state
    static func buttonColor(style: ButtonStyle, state: ButtonState) -> Color {
        switch (style, state) {
        case (.primary, .normal):
            return buttonPrimary
        case (.primary, .hover):
            return buttonPrimaryHover
        case (.primary, .pressed):
            return buttonPrimaryPressed
        case (.primary, .disabled):
            return buttonPrimaryDisabled
        case (.secondary, .normal):
            return buttonSecondary
        case (.secondary, .hover):
            return buttonSecondaryHover
        case (.secondary, .pressed):
            return buttonSecondaryPressed
        case (.secondary, .disabled):
            return buttonPrimaryDisabled
        }
    }
    
    enum ButtonStyle {
        case primary, secondary
    }
    
    enum ButtonState {
        case normal, hover, pressed, disabled
    }
}