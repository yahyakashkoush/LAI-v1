import Foundation
import UIKit

// Factory for creating AI model instances
class AIModelFactory {
    
    // Create model instance based on type with improved initialization
    static func createModel(type: AIModelType) -> AIModelProtocol {
        // Make sure we validate the API keys first
        print("AIModelFactory: Creating AI model of type: \(type.rawValue)")
        print("AIModelFactory: API Keys valid: \(APIKeys.validateKeys())")
        
        // Create the model with proper initialization and pass API keys
        let model: AIModelProtocol
        
        switch type {
            case .gemini:
                let apiKey = APIKeys.gemini
                print("AIModelFactory: Gemini API key length: \(apiKey.count)")
                print("AIModelFactory: Gemini API key starts with: \(String(apiKey.prefix(10)))...")
                model = GeminiModel(apiKey: apiKey)
            case .mistral:
                let apiKey = APIKeys.mistral
                print("AIModelFactory: Mistral API key length: \(apiKey.count)")
                print("AIModelFactory: Mistral API key starts with: \(String(apiKey.prefix(10)))...")
                model = MistralModel(apiKey: apiKey)
            case .openRouter:
                let apiKey = APIKeys.openRouter
                print("AIModelFactory: OpenRouter API key length: \(apiKey.count)")
                print("AIModelFactory: OpenRouter API key starts with: \(String(apiKey.prefix(10)))...")
                model = OpenRouterModel(apiKey: apiKey)
        }
        
        print("AIModelFactory: Model created successfully")
        return model
    }
    
    // Helper method for image processing tasks
    static func createModelForImageAnalysis() -> AIModelProtocol {
        // Only Gemini supports image analysis natively
        return GeminiModel(apiKey: APIKeys.gemini)
    }
    
    // Helper method to compress images for better performance
    static func compressImage(_ image: UIImage, maxSizeBytes: Int = 4 * 1024 * 1024) -> UIImage {
        // Get current image data size
        guard let imageData = image.jpegData(compressionQuality: 1.0) else { return image }
        
        // If image is already smaller than max size, return it
        if imageData.count <= maxSizeBytes { return image }
        
        // Calculate scaling factor based on size ratio
        let scale = sqrt(Double(maxSizeBytes) / Double(imageData.count))
        let newSize = CGSize(
            width: Double(image.size.width) * scale,
            height: Double(image.size.height) * scale
        )
        
        // Create a new resized image
        UIGraphicsBeginImageContextWithOptions(newSize, false, 0.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let resizedImage = UIGraphicsGetImageFromCurrentImageContext() ?? image
        UIGraphicsEndImageContext()
        
        return resizedImage
    }
    
    // Method to get properly sized image data for API request
    static func prepareImageData(from image: UIImage) -> Data? {
        // Compress the image
        let processedImage = compressImage(image)
        
        // Try JPEG format first with decreasing quality
        for quality in stride(from: 0.8, to: 0.3, by: -0.1) {
            if let data = processedImage.jpegData(compressionQuality: quality) {
                if data.count <= 4 * 1024 * 1024 { // 4MB limit
                    return data
                }
            }
        }
        
        // If JPEG still too large, try PNG
        return processedImage.pngData()
    }
}
