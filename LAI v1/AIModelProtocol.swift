import Foundation
import UIKit

protocol AIModelProtocol {
    // Original methods
    func generateResponse(for prompt: String, image: UIImage?, fileURL: URL?, completion: @escaping (Result<String, Error>) -> Void)
    
    // Async methods used by the implementation classes
    func generateResponse(to prompt: String) async throws -> String
    func analyzeImage(_ image: UIImage, withPrompt prompt: String) async throws -> String
    var supportsImageAnalysis: Bool { get }
    var supportsFiles: Bool { get }
}

// MARK: - Error Type
enum AIModelError: Error {
    case invalidAPIKey
    case networkError
    case parsingError
    case unknownError
    case rateLimitExceeded
    case invalidInput(String)
    case imageAnalysisNotSupported
    case contextTooLong
    case serviceUnavailable
    
    var localizedDescription: String {
        switch self {
        case .invalidAPIKey:
            return "Invalid API key. Please check your API key in the settings."
        case .networkError:
            return "Network error. Please check your internet connection."
        case .parsingError:
            return "Error parsing response from AI service."
        case .unknownError:
            return "An unknown error occurred."
        case .rateLimitExceeded:
            return "Rate limit exceeded. Please try again later."
        case .invalidInput(let message):
            return "Invalid input: \(message)"
        case .imageAnalysisNotSupported:
            return "Image analysis is not supported by this model."
        case .contextTooLong:
            return "The conversation context is too long. Please start a new conversation."
        case .serviceUnavailable:
            return "The AI service is currently unavailable. Please try again later."
        }
    }
}
