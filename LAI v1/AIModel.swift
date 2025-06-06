import Foundation
import GoogleGenerativeAI
import UIKit

// Using the APIKeys defined in APIKey.swift

// MARK: - OpenRouter Models Constants
// Using a struct instead of enum to avoid conflicts with AIModelType
struct OpenRouterModels {
    static let claude3Opus = "anthropic/claude-3-opus-20240229"
    static let claude3Sonnet = "anthropic/claude-3-sonnet-20240229"
    static let claude3Haiku = "anthropic/claude-3-haiku-20240307"
    static let gpt4Turbo = "openai/gpt-4-turbo-preview"
    static let gpt4 = "openai/gpt-4"
    static let gpt35Turbo = "openai/gpt-3.5-turbo"
    static let llama270B = "meta-llama/llama-2-70b-chat"
    static let llama213B = "meta-llama/llama-2-13b-chat"
    static let mistralLarge = "mistralai/mistral-large-latest"
    static let mistralMedium = "mistralai/mistral-medium-latest"
    static let mistralSmall = "mistralai/mistral-small-latest"
    static let geminiPro = "google/gemini-pro"
    static let geminiUltra = "google/gemini-ultra"
    static let mixtral8x7B = "mistralai/mixtral-8x7b-instruct"
    static let neuralChat = "microsoft/phi-2"
    static let deepseek = "deepseek-ai/deepseek-coder-33b-instruct"
    static let commandR = "cohere/command-r"
    static let commandRPlus = "cohere/command-r-plus"
    static let solar = "upstage/solar-0-70b-16bit"
    static let yi34B = "01-ai/yi-34b-chat"
    static let nousHermes = "nousresearch/nous-hermes-2-mixtral-8x7b-dpo"
    static let openchat = "openchat/openchat-3.5-1210"
    static let qwen = "qwen/qwen-72b-chat"
    static let stableBeluga = "stabilityai/stable-beluga-2"
    static let starling = "berkeley-nest/starling-lm-7b-alpha"
    static let tulu = "allenai/tulu-2-dpo-70b"
    
    // Convert model ID to display name
    static func getDisplayName(for modelId: String) -> String {
        switch modelId {
        case OpenRouterModels.claude3Opus: return "Claude 3 Opus"
        case OpenRouterModels.claude3Sonnet: return "Claude 3 Sonnet"
        case OpenRouterModels.claude3Haiku: return "Claude 3 Haiku"
        case OpenRouterModels.gpt4Turbo: return "GPT-4 Turbo"
        case OpenRouterModels.gpt4: return "GPT-4"
        case OpenRouterModels.gpt35Turbo: return "GPT-3.5 Turbo"
        case OpenRouterModels.llama270B: return "Llama 2 70B"
        case OpenRouterModels.llama213B: return "Llama 2 13B"
        case OpenRouterModels.mistralLarge: return "Mistral Large"
        case OpenRouterModels.mistralMedium: return "Mistral Medium"
        case OpenRouterModels.mistralSmall: return "Mistral Small"
        case OpenRouterModels.geminiPro: return "Gemini Pro"
        case OpenRouterModels.geminiUltra: return "Gemini Ultra"
        case OpenRouterModels.mixtral8x7B: return "Mixtral 8x7B"
        case OpenRouterModels.neuralChat: return "Neural Chat"
        case OpenRouterModels.deepseek: return "Deepseek Coder"
        case OpenRouterModels.commandR: return "Command R"
        case OpenRouterModels.commandRPlus: return "Command R+"
        case OpenRouterModels.solar: return "Solar"
        case OpenRouterModels.yi34B: return "Yi 34B"
        case OpenRouterModels.nousHermes: return "Nous Hermes"
        case OpenRouterModels.openchat: return "OpenChat"
        case OpenRouterModels.qwen: return "Qwen"
        case OpenRouterModels.stableBeluga: return "Stable Beluga"
        case OpenRouterModels.starling: return "Starling"
        case OpenRouterModels.tulu: return "Tulu"
        default: return modelId.components(separatedBy: "/").last ?? modelId
        }
    }
    
    // Get description for model ID
    static func getDescription(for modelId: String) -> String {
        switch modelId {
        case OpenRouterModels.claude3Opus: return "Most capable Claude model"
        case OpenRouterModels.claude3Sonnet: return "Balanced Claude model"
        case OpenRouterModels.claude3Haiku: return "Fastest Claude model"
        case OpenRouterModels.gpt4Turbo: return "Latest GPT-4 model"
        case OpenRouterModels.gpt4: return "Standard GPT-4 model"
        case OpenRouterModels.gpt35Turbo: return "Fast and efficient GPT-3.5"
        case OpenRouterModels.llama270B: return "Large Llama 2 model"
        case OpenRouterModels.llama213B: return "Compact Llama 2 model"
        case OpenRouterModels.mistralLarge: return "Most capable Mistral model"
        case OpenRouterModels.mistralMedium: return "Balanced Mistral model"
        case OpenRouterModels.mistralSmall: return "Fast Mistral model"
        case OpenRouterModels.geminiPro: return "Balanced Gemini model"
        case OpenRouterModels.geminiUltra: return "Most capable Gemini model"
        case OpenRouterModels.mixtral8x7B: return "Mixtral model with 8 experts"
        case OpenRouterModels.neuralChat: return "Neural Chat model"
        case OpenRouterModels.deepseek: return "Code optimized model"
        case OpenRouterModels.commandR: return "Command R model"
        case OpenRouterModels.commandRPlus: return "Enhanced Command R model"
        case OpenRouterModels.solar: return "Large Solar model"
        case OpenRouterModels.yi34B: return "Yi 34B chat model"
        case OpenRouterModels.nousHermes: return "Nous Hermes 2 DPO model"
        case OpenRouterModels.openchat: return "OpenChat 3.5 model"
        case OpenRouterModels.qwen: return "Qwen 72B chat model"
        case OpenRouterModels.stableBeluga: return "Stable Beluga 2 model"
        case OpenRouterModels.starling: return "Starling LM model"
        case OpenRouterModels.tulu: return "Tulu 2 DPO model"
        default: return "AI model"
        }
    }
}

// AIModelType is defined in AIModelType.swift
extension AIModelType {
    var supportsImages: Bool {
        switch self {
        case .gemini:
            return true
        case .openRouter:
            return true
        case .mistral:
            return false
        }
    }
    
    var minWordLimit: Int {
        switch self {
        case .gemini:
            return 2
        case .openRouter:
            return 2
        case .mistral:
            return 3
        }
    }
    
    var maxModelContextLength: Int {
        switch self {
        case .gemini:
            return 30000
        case .openRouter:
            return 24000
        case .mistral:
            return 8000
        }
    }
    
    var supportsImageAnalysis: Bool {
        switch self {
        case .gemini:
            return true
        case .openRouter:
            return true
        case .mistral:
            return false
        }
    }
    
    var supportsFiles: Bool {
        switch self {
        case .gemini:
            return true
        case .openRouter:
            return true
        case .mistral:
            return false
        }
    }
}

// Extending the AIModelProtocol from AIModelProtocol.swift with additional methods
extension AIModelProtocol {
    func generateResponse(to prompt: String) async throws -> String {
        throw NSError(domain: "NotImplemented", code: -1, userInfo: [NSLocalizedDescriptionKey: "This method must be implemented by concrete classes"])
    }
    
    func analyzeImage(_ image: UIImage, withPrompt prompt: String) async throws -> String {
        throw NSError(domain: "NotImplemented", code: -1, userInfo: [NSLocalizedDescriptionKey: "This method must be implemented by concrete classes"])
    }
    
    var supportsImageAnalysis: Bool { false }
    var supportsFiles: Bool { false }
}

// MARK: - Gemini Implementation
class GeminiModel: AIModelProtocol {
    private let model: GenerativeModel
    private var responseCache = [String: String]() // Simple cache for faster responses
    
    init(apiKey: String) {
        self.model = GenerativeModel(name: "gemini-1.5-flash", apiKey: apiKey)
    }
    
    var supportsImageAnalysis: Bool { true }
    var supportsFiles: Bool { true }
    
    func generateResponse(for prompt: String, image: UIImage?, fileURL: URL?, completion: @escaping (Result<String, Error>) -> Void) {
        Task {
            do {
                if let image = image {
                    let result = try await analyzeImage(image, withPrompt: prompt)
                    completion(.success(result))
                } else {
                    let result = try await generateResponse(to: prompt)
                    completion(.success(result))
                }
            } catch {
                completion(.failure(error))
            }
        }
    }
    
    func generateResponse(to prompt: String) async throws -> String {
        print("GeminiModel: generateResponse called with prompt length: \(prompt.count)")
        
        // Check cache first for common queries
        if let cachedResponse = responseCache[prompt] {
            print("GeminiModel: Using cached response for prompt")
            return cachedResponse
        }
        
        // For very short queries, respond quickly with predefined responses
        if prompt.lowercased().trimmingCharacters(in: .whitespacesAndNewlines).count < 5 {
            print("GeminiModel: Using quick response for short prompt")
            let quickResponse = await getQuickResponse(for: prompt.lowercased())
            // Cache the response
            responseCache[prompt] = quickResponse
            return quickResponse
        }
        
        print("GeminiModel: Calling Gemini API...")
        
        // For normal queries, use the model
        do {
            let response = try await model.generateContent(prompt)
            let responseText = response.text ?? "No response generated"
            
            print("GeminiModel: Received response from API, length: \(responseText.count)")
            
            // Cache the response if it's not too long (to save memory)
            if responseText.count < 1000 {
                responseCache[prompt] = responseText
            }
            
            return responseText
        } catch {
            print("GeminiModel: Error from API: \(error)")
            throw error
        }
    }
    
    // Helper method for quick responses to very short queries
    private func getQuickResponse(for prompt: String) async -> String {
        let simplePrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        switch simplePrompt {
        case "hi", "hello", "hey":
            return "Hello! How can I assist you today?"
        case "?":
            return "I'm your AI assistant. You can ask me questions or chat with me about various topics."
        case "ok", "okay":
            return "Great! What would you like to discuss or ask about?"
        case "thx", "thanks", "thank you":
            return "You're welcome! Is there anything else I can help with?"
        default:
            // For other short queries, still return a quick response
            return "I'm here to help! Could you provide more details about what you'd like to know?"
        }
    }
    
    func analyzeImage(_ image: UIImage, withPrompt prompt: String) async throws -> String {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw NSError(domain: "Image conversion failed", code: -1)
        }
        
        let response = try await model.generateContent([
            ModelContent(role: "user", parts: [
                ModelContent.Part.text(prompt),
                ModelContent.Part.data(mimetype: "image/jpeg", imageData)
            ])
        ])
        
        return response.text ?? "No response generated"
    }
}

// MARK: - Mistral Implementation
class MistralModel: AIModelProtocol {
    private let apiKey: String
    private let endpoint = "https://api.mistral.ai/v1/chat/completions"
    private var responseCache = [String: String]() // Simple cache for faster responses
    
    init(apiKey: String) {
        self.apiKey = apiKey
    }
    
    var supportsImageAnalysis: Bool { false }
    var supportsFiles: Bool { false }
    
    func generateResponse(for prompt: String, image: UIImage?, fileURL: URL?, completion: @escaping (Result<String, Error>) -> Void) {
        if image != nil {
            completion(.failure(NSError(domain: "Image analysis not supported", code: -1, userInfo: [NSLocalizedDescriptionKey: "Mistral model does not support image analysis"])))
            return
        }
        
        Task {
            do {
                let result = try await generateResponse(to: prompt)
                completion(.success(result))
            } catch {
                completion(.failure(error))
            }
        }
    }
    
    func generateResponse(to prompt: String) async throws -> String {
        guard let url = URL(string: endpoint) else {
            throw NSError(domain: "Invalid URL", code: -1)
        }
        
        let requestBody: [String: Any] = [
            "model": "mistral-large-latest",
            "messages": [
                ["role": "user", "content": prompt]
            ],
            "temperature": 0.7,
            "max_tokens": 1000
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: requestBody)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NSError(domain: "Invalid response", code: -1)
        }
        
        guard httpResponse.statusCode == 200 else {
            if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let error = errorJson["error"] as? [String: Any],
               let message = error["message"] as? String {
                throw NSError(domain: "Mistral API Error", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: message])
            }
            throw NSError(domain: "Mistral API Error", code: httpResponse.statusCode)
        }
        
        let mistralResponse = try JSONDecoder().decode(MistralResponse.self, from: data)
        let responseText = mistralResponse.choices.first?.message.content ?? "No response generated"
        
        // Cache the response if it's not too long (to save memory)
        if responseText.count < 1000 {
            responseCache[prompt] = responseText
        }
        
        return responseText
    }
    
    func analyzeImage(_ image: UIImage, withPrompt prompt: String) async throws -> String {
        throw NSError(domain: "Image analysis not supported", code: -1, userInfo: [NSLocalizedDescriptionKey: "Mistral model does not support image analysis"])
    }
    
    // Helper method for quick responses to very short queries
    private func getQuickResponse(for prompt: String) -> String {
        let simplePrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        switch simplePrompt {
        case "hi", "hello", "hey":
            return "Hello! How can I assist you today?"
        case "?":
            return "I'm your AI assistant. You can ask me questions or chat with me about various topics."
        case "ok", "okay":
            return "Great! What would you like to discuss or ask about?"
        case "thx", "thanks", "thank you":
            return "You're welcome! Is there anything else I can help with?"
        default:
            // For other short queries, still return a quick response
            return "I'm here to help! Could you provide more details about what you'd like to know?"
        }
    }
}

// MARK: - OpenRouter Implementation
class OpenRouterModel: AIModelProtocol {
    private var responseCache = [String: String]() // Simple cache for faster responses
    private let apiKey: String
    private let endpoint = "https://openrouter.ai/api/v1/chat/completions"
    private let selectedModel: String
    
    init(apiKey: String, model: String = OpenRouterModels.claude3Sonnet) {
        self.apiKey = apiKey
        self.selectedModel = model
    }
    
    var supportsImageAnalysis: Bool {
        // Models that support image analysis
        let imageCapableModels = [
            OpenRouterModels.gpt4Turbo,
            OpenRouterModels.gpt4,
            OpenRouterModels.claude3Opus,
            OpenRouterModels.claude3Sonnet,
            OpenRouterModels.claude3Haiku,
            OpenRouterModels.geminiPro,
            OpenRouterModels.geminiUltra
        ]
        
        if imageCapableModels.contains(selectedModel) {
            return true
        } else {
            return false
        }
    }
    
    var supportsFiles: Bool { true }
    
    func generateResponse(for prompt: String, image: UIImage?, fileURL: URL?, completion: @escaping (Result<String, Error>) -> Void) {
        Task {
            do {
                if let image = image, supportsImageAnalysis {
                    let result = try await analyzeImage(image, withPrompt: prompt)
                    completion(.success(result))
                } else if image != nil && !supportsImageAnalysis {
                    completion(.failure(NSError(domain: "Image analysis not supported", code: -1, userInfo: [NSLocalizedDescriptionKey: "Selected model does not support image analysis"])))
                } else {
                    let result = try await generateResponse(to: prompt)
                    completion(.success(result))
                }
            } catch {
                completion(.failure(error))
            }
        }
    }
    
    func generateResponse(to prompt: String) async throws -> String {
        guard let url = URL(string: endpoint) else {
            throw NSError(domain: "Invalid URL", code: -1)
        }
        
        let requestBody: [String: Any] = [
            "model": selectedModel,
            "messages": [
                ["role": "user", "content": prompt]
            ],
            "temperature": 0.7,
            "max_tokens": 1000
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: requestBody)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NSError(domain: "Invalid response", code: -1)
        }
        
        guard httpResponse.statusCode == 200 else {
            if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let error = errorJson["error"] as? [String: Any],
               let message = error["message"] as? String {
                throw NSError(domain: "OpenRouter API Error", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: message])
            }
            throw NSError(domain: "OpenRouter API Error", code: httpResponse.statusCode)
        }
        
        let openRouterResponse = try JSONDecoder().decode(OpenRouterResponse.self, from: data)
        return openRouterResponse.choices.first?.message.content ?? "No response generated"
    }
    
    // Helper method for quick responses to very short queries
    private func getQuickResponse(for prompt: String) -> String {
        let simplePrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        switch simplePrompt {
        case "hi", "hello", "hey":
            return "Hello! How can I assist you today?"
        case "?":
            return "I'm your AI assistant. You can ask me questions or chat with me about various topics."
        case "ok", "okay":
            return "Great! What would you like to discuss or ask about?"
        case "thx", "thanks", "thank you":
            return "You're welcome! Is there anything else I can help with?"
        default:
            // For other short queries, still return a quick response
            return "I'm here to help! Could you provide more details about what you'd like to know?"
        }
    }
    
    func analyzeImage(_ image: UIImage, withPrompt prompt: String) async throws -> String {
        guard supportsImageAnalysis else {
            throw NSError(domain: "Image analysis not supported", code: -1, 
                         userInfo: [NSLocalizedDescriptionKey: "Selected model does not support image analysis"])
        }
        
        guard let url = URL(string: endpoint) else {
            throw NSError(domain: "Invalid URL", code: -1)
        }
        
        // Resize image if it's too large (over 5MB)
        var processedImage = image
        var imageData = image.jpegData(compressionQuality: 0.8)
        
        if let data = imageData, data.count > 5 * 1024 * 1024 {
            // Reduce quality and size for very large images
            let scale = sqrt(5.0 * 1024 * 1024 / Double(data.count))
            let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            
            UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
            image.draw(in: CGRect(origin: .zero, size: newSize))
            if let resizedImage = UIGraphicsGetImageFromCurrentImageContext() {
                processedImage = resizedImage
            }
            UIGraphicsEndImageContext()
            
            // Try again with resized image and adjust compression if needed
            var compressionQuality: CGFloat = 0.7
            repeat {
                imageData = processedImage.jpegData(compressionQuality: compressionQuality)
                compressionQuality -= 0.1
            } while (imageData != nil) && (imageData!.count > 5 * 1024 * 1024) && (compressionQuality > 0.3)
        }
        
        guard let finalImageData = imageData else {
            throw NSError(domain: "Image conversion failed", code: -1)
        }
        
        let base64Image = finalImageData.base64EncodedString()
        
        // Adjust message format based on the selected model
        var requestBody: [String: Any]
        
        // Check if it's a Gemini model
        if selectedModel == OpenRouterModels.geminiPro || selectedModel == OpenRouterModels.geminiUltra {
            // Google Gemini format
            requestBody = [
                "model": selectedModel,
                "contents": [
                    [
                        "role": "user",
                        "parts": [
                            ["text": prompt],
                            ["inline_data": [
                                "mime_type": "image/jpeg",
                                "data": base64Image
                            ]]
                        ]
                    ]
                ],
                "temperature": 0.7,
                "max_output_tokens": 1000
            ]
        } else if selectedModel == OpenRouterModels.claude3Opus || selectedModel == OpenRouterModels.claude3Sonnet || selectedModel == OpenRouterModels.claude3Haiku {
            // Claude format
            requestBody = [
                "model": selectedModel,
                "messages": [
                    [
                        "role": "user",
                        "content": [
                            ["type": "text", "text": prompt],
                            ["type": "image", "source": ["type": "base64", "media_type": "image/jpeg", "data": base64Image]]
                        ]
                    ]
                ],
                "temperature": 0.7,
                "max_tokens": 1000
            ]
        } else {
            // Default OpenAI/GPT format
            requestBody = [
                "model": selectedModel,
                "messages": [
                    [
                        "role": "user",
                        "content": [
                            ["type": "text", "text": prompt],
                            [
                                "type": "image_url",
                                "image_url": [
                                    "url": "data:image/jpeg;base64,\(base64Image)"
                                ]
                            ]
                        ]
                    ]
                ],
                "temperature": 0.7,
                "max_tokens": 1000
            ]
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: requestBody)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NSError(domain: "Invalid response", code: -1)
        }
        
        guard httpResponse.statusCode == 200 else {
            if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let error = errorJson["error"] as? [String: Any],
               let message = error["message"] as? String {
                throw NSError(domain: "OpenRouter API Error", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: message])
            }
            throw NSError(domain: "OpenRouter API Error", code: httpResponse.statusCode)
        }
        
        let openRouterResponse = try JSONDecoder().decode(OpenRouterResponse.self, from: data)
        return openRouterResponse.choices.first?.message.content ?? "No response generated"
    }
}

// MARK: - Response Models
struct MistralResponse: Codable {
    struct Choice: Codable {
        struct Message: Codable {
            let content: String
        }
        let message: Message
    }
    let choices: [Choice]
}

struct OpenRouterResponse: Codable {
    let id: String
    let choices: [Choice]
    let created: Int
    let model: String
    
    struct Choice: Codable {
        let message: Message
        let finishReason: String?
        
        enum CodingKeys: String, CodingKey {
            case message
            case finishReason = "finish_reason"
        }
    }
    
    struct Message: Codable {
        let role: String
        let content: String
    }
}

// Removed duplicate AIModelFactory - using the one in AIModelFactory.swift instead

