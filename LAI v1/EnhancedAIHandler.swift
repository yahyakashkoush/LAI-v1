import Foundation
import UIKit

class EnhancedAIHandler: ObservableObject {
    
    // MARK: - Properties
    
    private let maxContextLength = 4000
    private let maxMessagesInContext = 15
    private let maxTokensPerMessage = 200
    private let maxRetries = 3
    private let retryDelay: TimeInterval = 1.0
    
    // Error tracking
    private var errorCount = 0
    private var lastErrorTime: Date?
    
    // MARK: - Public Methods
    
    func generateResponse(
        prompt: String,
        messages: [Message],
        replyToMessageId: UUID? = nil,
        selectedModel: AIModelType,
        image: UIImage? = nil
    ) async throws -> String {
        
        print("EnhancedAIHandler: Generating response with \(messages.count) messages in context")
        
        // Validate input
        guard !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || image != nil else {
            throw AIModelError.invalidInput("Empty prompt and no image provided")
        }
        
        // Check rate limiting
        if let lastError = lastErrorTime, Date().timeIntervalSince(lastError) < 60 && errorCount > 5 {
            throw AIModelError.rateLimitExceeded
        }
        
        let aiModel = AIModelFactory.createModel(type: selectedModel)
        
        // Retry logic with exponential backoff
        var lastError: Error?
        for attempt in 1...maxRetries {
            do {
                let result: String
                if let image = image {
                    result = try await handleImageAnalysis(
                        image: image,
                        prompt: prompt,
                        messages: messages,
                        replyToMessageId: replyToMessageId,
                        aiModel: aiModel
                    )
                } else {
                    result = try await handleTextResponse(
                        prompt: prompt,
                        messages: messages,
                        replyToMessageId: replyToMessageId,
                        aiModel: aiModel
                    )
                }
                
                // Reset error tracking on success
                errorCount = 0
                lastErrorTime = nil
                
                return result
                
            } catch {
                lastError = error
                errorCount += 1
                lastErrorTime = Date()
                
                print("EnhancedAIHandler: Attempt \(attempt) failed: \(error)")
                
                // Don't retry for certain errors
                if let aiError = error as? AIModelError {
                    switch aiError {
                    case .invalidAPIKey, .rateLimitExceeded:
                        throw error
                    default:
                        break
                    }
                }
                
                // Wait before retry (exponential backoff)
                if attempt < maxRetries {
                    let delay = retryDelay * pow(2.0, Double(attempt - 1))
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                }
            }
        }
        
        // All retries failed
        throw lastError ?? AIModelError.unknownError
    }
    
    func validateAndCleanInput(_ input: String) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Remove excessive whitespace
        let cleaned = trimmed.replacingOccurrences(
            of: "\\s+",
            with: " ",
            options: .regularExpression
        )
        
        return cleaned
    }
    
    func isResponseIncomplete(_ response: String) -> Bool {
        let trimmed = response.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Check if response is suspiciously short
        if trimmed.count < 20 {
            return true
        }
        
        // Check for common incomplete indicators
        let incompleteIndicators = [
            "...",
            "[truncated]",
            "[incomplete]",
            "[cut off]"
        ]
        
        for indicator in incompleteIndicators {
            if trimmed.lowercased().contains(indicator.lowercased()) {
                return true
            }
        }
        
        // Check for incomplete code blocks
        let codeBlockMatches = response.matches(of: /```/)
        if codeBlockMatches.count % 2 != 0 {
            return true
        }
        
        // Check if ends abruptly (doesn't end with proper punctuation or closing)
        let lastChar = trimmed.last
        let properEndings: Set<Character> = [".", "!", "?", ")", "]", "}", ">", "\"", "'", "`"]
        
        if let lastChar = lastChar, !properEndings.contains(lastChar) && !lastChar.isWhitespace {
            // Allow for code or technical responses that might end with other characters
            let technicalEndings: Set<Character> = [";", ":", ",", "=", "+", "-", "*", "/", "\\"]
            if !technicalEndings.contains(lastChar) {
                return true
            }
        }
        
        return false
    }
    
    func handleAIError(_ error: Error) -> String {
        if let aiError = error as? AIModelError {
            switch aiError {
            case .invalidAPIKey:
                return "Invalid API key. Please check your API key settings."
            case .networkError:
                return "Network error. Please check your internet connection and try again."
            case .parsingError:
                return "Error parsing response. Please try again."
            case .rateLimitExceeded:
                return "Rate limit exceeded. Please wait a moment before trying again."
            case .unknownError:
                return "An unknown error occurred. Please try again."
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
        
        // Handle other common error types
        if error.localizedDescription.contains("timeout") {
            return "Request timed out. Please try again."
        }
        
        if error.localizedDescription.contains("unauthorized") || error.localizedDescription.contains("401") {
            return "Authentication failed. Please check your API key."
        }
        
        if error.localizedDescription.contains("forbidden") || error.localizedDescription.contains("403") {
            return "Access forbidden. Please check your API permissions."
        }
        
        if error.localizedDescription.contains("not found") || error.localizedDescription.contains("404") {
            return "Service not found. Please try again later."
        }
        
        if error.localizedDescription.contains("server") || error.localizedDescription.contains("500") {
            return "Server error. Please try again later."
        }
        
        // Default fallback
        return "An error occurred: \(error.localizedDescription)"
    }
    
    func buildEditContext(
        originalMessage: Message,
        newText: String,
        messages: [Message]
    ) -> String {
        let conversationContext = buildIntelligentContext(
            messages: messages,
            maxLength: maxContextLength / 2,
            focusMessage: originalMessage
        )
        
        return """
        [CONVERSATION CONTEXT]
        \(conversationContext)
        
        [EDIT CONTEXT]
        User edited their message from:
        "\(originalMessage.text)"
        
        To:
        "\(newText)"
        
        Please provide an updated response that addresses the edited message while maintaining conversation continuity.
        """
    }
    
    func needsSummarization(messages: [Message]) -> Bool {
        let totalCharacters = messages.reduce(0) { $0 + $1.characterCount }
        let totalTokens = messages.reduce(0) { $0 + $1.estimatedTokens }
        
        return totalCharacters > maxContextLength * 2 || 
               totalTokens > 3000 || 
               messages.count > maxMessagesInContext * 2
    }
    
    func generateConversationSummary(
        messages: [Message],
        selectedModel: AIModelType
    ) async throws -> String {
        let aiModel = AIModelFactory.createModel(type: selectedModel)
        
        let recentMessages = Array(messages.suffix(20))
        let conversationText = recentMessages.map { message in
            let sender = message.isUser ? "User" : "Assistant"
            let content = message.hasValidImage ? "[Image: \(message.text)]" : message.text
            return "\(sender): \(content)"
        }.joined(separator: "\n")
        
        let summaryPrompt = """
        Summarize this conversation concisely, highlighting key topics and important information:
        
        \(conversationText)
        
        Provide a brief summary that captures the main discussion points:
        """
        
        return try await aiModel.generateResponse(to: summaryPrompt)
    }
    
    // MARK: - Private Methods
    
    private func handleImageAnalysis(
        image: UIImage,
        prompt: String,
        messages: [Message],
        replyToMessageId: UUID?,
        aiModel: AIModelProtocol
    ) async throws -> String {
        
        guard aiModel.supportsImageAnalysis else {
            throw AIModelError.imageAnalysisNotSupported
        }
        
        let conversationContext = buildIntelligentContext(
            messages: messages,
            maxLength: maxContextLength / 3
        )
        
        let replyContext = buildReplyContext(
            messages: messages,
            replyToMessageId: replyToMessageId
        )
        
        var fullPrompt = prompt.isEmpty ? 
            "Please analyze this image and describe what you see in detail." : prompt
        
        if !replyContext.isEmpty {
            fullPrompt = """
            \(replyContext)
            
            Regarding the image: \(fullPrompt)
            """
        }
        
        if !conversationContext.isEmpty {
            fullPrompt = """
            [CONVERSATION CONTEXT]
            \(conversationContext)
            
            [CURRENT REQUEST]
            \(fullPrompt)
            
            Please analyze the image while considering our conversation history.
            """
        }
        
        print("EnhancedAIHandler: Analyzing image with context length: \(fullPrompt.count)")
        
        return try await aiModel.analyzeImage(image, withPrompt: fullPrompt)
    }
    
    private func handleTextResponse(
        prompt: String,
        messages: [Message],
        replyToMessageId: UUID?,
        aiModel: AIModelProtocol
    ) async throws -> String {
        
        let conversationContext = buildIntelligentContext(messages: messages)
        let replyContext = buildReplyContext(
            messages: messages,
            replyToMessageId: replyToMessageId
        )
        
        var fullPrompt = buildComprehensivePrompt(
            userPrompt: prompt,
            conversationContext: conversationContext,
            replyContext: replyContext
        )
        
        print("EnhancedAIHandler: Generated prompt with length: \(fullPrompt.count)")
        
        return try await aiModel.generateResponse(to: fullPrompt)
    }
    
    private func buildIntelligentContext(
        messages: [Message],
        maxLength: Int? = nil,
        focusMessage: Message? = nil
    ) -> String {
        let contextMaxLength = maxLength ?? maxContextLength
        
        // Filter valid messages
        let validMessages = messages.filter { $0.isValid && !$0.isSystemMessage }
        
        // Prioritize recent messages and focus message
        let prioritizedMessages = prioritizeMessages(
            messages: validMessages,
            focusMessage: focusMessage
        )
        
        var context = ""
        var currentLength = 0
        
        for (index, message) in prioritizedMessages.enumerated() {
            let messageContext = formatMessageForContext(message, index: index + 1)
            
            if currentLength + messageContext.count > contextMaxLength {
                break
            }
            
            context += messageContext + "\n"
            currentLength += messageContext.count
        }
        
        return context.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func prioritizeMessages(
        messages: [Message],
        focusMessage: Message?
    ) -> [Message] {
        let recentMessages = Array(messages.suffix(maxMessagesInContext))
        
        // Always include focus message if provided
        var prioritized = recentMessages
        if let focus = focusMessage,
           !prioritized.contains(where: { $0.id == focus.id }) {
            prioritized.insert(focus, at: max(0, prioritized.count - 3))
        }
        
        return prioritized.sorted { $0.timestamp < $1.timestamp }
    }
    
    private func formatMessageForContext(_ message: Message, index: Int) -> String {
        let sender = message.isUser ? "User" : "Assistant"
        let timestamp = formatTimestampForContext(message.timestamp)
        
        var content = message.text
        if content.count > maxTokensPerMessage {
            content = String(content.prefix(maxTokensPerMessage)) + "..."
        }
        
        let imageIndicator = message.hasValidImage ? " [📷 Image]" : ""
        let replyIndicator = message.isReply ? " [↳ Reply]" : ""
        
        return "\(index). \(sender)\(imageIndicator)\(replyIndicator) (\(timestamp)): \(content)"
    }
    
    private func formatTimestampForContext(_ timestamp: Date) -> String {
        let formatter = DateFormatter()
        let calendar = Calendar.current
        
        if calendar.isDateInToday(timestamp) {
            formatter.timeStyle = .short
            return formatter.string(from: timestamp)
        } else if calendar.isDateInYesterday(timestamp) {
            return "Yesterday"
        } else {
            formatter.dateFormat = "MMM d"
            return formatter.string(from: timestamp)
        }
    }
    
    private func buildReplyContext(
        messages: [Message],
        replyToMessageId: UUID?
    ) -> String {
        guard let replyToId = replyToMessageId,
              let replyToMessage = messages.first(where: { $0.id == replyToId }) else {
            return ""
        }
        
        let messageAuthor = replyToMessage.isUser ? "your message" : "my previous response"
        let messageType = replyToMessage.hasValidImage ? " (with image)" : ""
        
        var context = """
        [REPLY CONTEXT]
        You are responding to \(messageAuthor)\(messageType):
        "\(replyToMessage.text)"
        """
        
        // Add surrounding context for better understanding
        if let messageIndex = messages.firstIndex(where: { $0.id == replyToId }) {
            var surroundingContext = ""
            
            // Add previous message for context
            if messageIndex > 0 {
                let previousMessage = messages[messageIndex - 1]
                let previousAuthor = previousMessage.isUser ? "User" : "Assistant"
                surroundingContext += "Previous: \(previousAuthor) said \"\(String(previousMessage.text.prefix(100)))\"\n"
            }
            
            // Add next message for context if available
            if messageIndex < messages.count - 1 {
                let nextMessage = messages[messageIndex + 1]
                let nextAuthor = nextMessage.isUser ? "User" : "Assistant"
                surroundingContext += "Following: \(nextAuthor) said \"\(String(nextMessage.text.prefix(100)))\"\n"
            }
            
            if !surroundingContext.isEmpty {
                context += "\n\nSurrounding context:\n\(surroundingContext)"
            }
        }
        
        context += "\nPlease respond specifically to this message while maintaining conversation flow.\n[/REPLY CONTEXT]"
        
        return context
    }
    
    private func buildComprehensivePrompt(
        userPrompt: String,
        conversationContext: String,
        replyContext: String
    ) -> String {
        var sections: [String] = []
        
        // Add conversation context if available
        if !conversationContext.isEmpty {
            sections.append("""
            [CONVERSATION HISTORY]
            \(conversationContext)
            [/CONVERSATION HISTORY]
            """)
        }
        
        // Add reply context if this is a reply
        if !replyContext.isEmpty {
            sections.append(replyContext)
        }
        
        // Add current user message
        sections.append("""
        [CURRENT MESSAGE]
        \(userPrompt)
        [/CURRENT MESSAGE]
        """)
        
        // Add instructions
        var instructions = "Please provide a helpful, accurate response"
        
        if !conversationContext.isEmpty && !replyContext.isEmpty {
            instructions += " that specifically addresses the user's reply while considering our conversation history"
        } else if !conversationContext.isEmpty {
            instructions += " that takes into account our conversation history"
        } else if !replyContext.isEmpty {
            instructions += " that directly addresses the user's reply"
        }
        
        instructions += ". Be natural, contextually aware, and maintain conversation flow."
        
        sections.append("""
        [INSTRUCTIONS]
        \(instructions)
        [/INSTRUCTIONS]
        """)
        
        return sections.joined(separator: "\n\n")
    }
    
    func extractTopics(from messages: [Message]) -> Set<String> {
        let recentMessages = Array(messages.suffix(10))
        var topics: Set<String> = []
        
        for message in recentMessages {
            let text = message.text.lowercased()
            
            // Technology topics
            if text.contains("code") || text.contains("program") || text.contains("function") || text.contains("algorithm") {
                topics.insert("programming")
            }
            
            if text.contains("design") || text.contains("ui") || text.contains("interface") {
                topics.insert("design")
            }
            
            if text.contains("data") || text.contains("analysis") || text.contains("statistics") {
                topics.insert("data")
            }
            
            // Content topics
            if message.hasValidImage || text.contains("image") || text.contains("photo") || text.contains("picture") {
                topics.insert("visual")
            }
            
            if text.contains("help") || text.contains("how") || text.contains("what") || text.contains("why") {
                topics.insert("question")
            }
            
            if text.contains("explain") || text.contains("understand") || text.contains("learn") {
                topics.insert("education")
            }
        }
        
        return topics
    }
    
    func generateSuggestedPrompts(for messages: [Message]) -> [String] {
        let topics = extractTopics(from: messages)
        var suggestions: [String] = []
        
        if topics.contains("programming") {
            suggestions.append("Can you explain this code in more detail?")
            suggestions.append("Show me an example implementation")
            suggestions.append("What are the best practices here?")
        }
        
        if topics.contains("visual") {
            suggestions.append("Analyze another image")
            suggestions.append("Compare this with the previous image")
            suggestions.append("What details am I missing?")
        }
        
        if topics.contains("question") {
            suggestions.append("Can you elaborate on that?")
            suggestions.append("What are the alternatives?")
            suggestions.append("Give me more examples")
        }
        
        if topics.contains("education") {
            suggestions.append("Can you simplify this explanation?")
            suggestions.append("What should I learn next?")
            suggestions.append("Test my understanding")
        }
        
        // Always include general follow-ups
        suggestions.append("Continue with this topic")
        suggestions.append("What else should I know?")
        suggestions.append("Summarize our discussion")
        
        return Array(Set(suggestions).prefix(6))
    }
}