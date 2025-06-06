import Foundation

enum AIModelType: String, Codable, CaseIterable {
    case gemini
    case mistral
    case openRouter
    
    var displayName: String {
        switch self {
        case .gemini:
            return "Gemini"
        case .mistral:
            return "Mistral"
        case .openRouter:
            return "OpenRouter"
        }
    }
    
    var icon: String {
        switch self {
        case .gemini:
            return "sparkles"
        case .mistral:
            return "wind"
        case .openRouter:
            return "network"
        }
    }
}
