import Foundation

// MARK: - Conversation Data Validator
class ConversationValidator {
    static let shared = ConversationValidator()
    
    private init() {}
    
    // MARK: - Validation Methods
    
    func validateConversation(_ conversation: Conversation) -> ValidationResult {
        var issues: [String] = []
        
        // Validate ID
        if conversation.id.uuidString.isEmpty {
            issues.append("Invalid conversation ID")
        }
        
        // Validate title
        if conversation.title.safelyTrimmed.isEmpty {
            issues.append("Empty conversation title")
        }
        
        // Validate dates
        if conversation.dateCreated > Date().timeIntervalSince1970 + 3600 {
            issues.append("Future creation date")
        }
        
        if conversation.lastModified < conversation.dateCreated {
            issues.append("Last modified date is before creation date")
        }
        
        return ValidationResult(isValid: issues.isEmpty, issues: issues)
    }
    
    func validateMessage(_ message: Message) -> ValidationResult {
        var issues: [String] = []
        
        // Use existing validation
        let deepValidationIssues = message.performDeepValidation()
        issues.append(contentsOf: deepValidationIssues)
        
        // Additional validation
        if message.text.count > 100000 {
            issues.append("Message text is extremely long")
        }
        
        if let imageData = message.imageData, imageData.count > 50_000_000 {
            issues.append("Image data is too large (>50MB)")
        }
        
        return ValidationResult(isValid: issues.isEmpty, issues: issues)
    }
    
    func validateConversationHistory(_ messages: [Message]) -> ValidationResult {
        var issues: [String] = []
        
        // Check for duplicate message IDs
        let messageIds = messages.map { $0.id }
        let uniqueIds = Set(messageIds)
        if messageIds.count != uniqueIds.count {
            issues.append("Duplicate message IDs found")
        }
        
        // Check for orphaned replies
        let allMessageIds = Set(messageIds)
        for message in messages where message.isReply {
            if let originalId = message.originalMessageID, !allMessageIds.contains(originalId) {
                issues.append("Orphaned reply message: \(message.id)")
            }
        }
        
        // Check chronological order
        for i in 1..<messages.count {
            if messages[i].timestamp < messages[i-1].timestamp {
                issues.append("Messages not in chronological order")
                break
            }
        }
        
        // Check for excessive message count
        if messages.count > 10000 {
            issues.append("Conversation has excessive message count: \(messages.count)")
        }
        
        return ValidationResult(isValid: issues.isEmpty, issues: issues)
    }
    
    // MARK: - Cleanup Methods
    
    func cleanupConversation(_ conversation: inout Conversation) {
        // Clean title
        conversation.title = StringSafetyHelper.validateAndSanitizeText(conversation.title)
        if conversation.title.isEmpty {
            conversation.title = "Untitled Conversation"
        }
        
        // Ensure valid dates (dateCreated is immutable, so we can only fix lastModified)
        if conversation.lastModified < conversation.dateCreated {
            conversation.lastModified = conversation.dateCreated
        }
        
        // If dateCreated is in the future, we can't fix it directly since it's immutable
        // This would need to be handled by creating a new Conversation instance
        let now = Date().timeIntervalSince1970
        if conversation.dateCreated > now {
            print("ConversationValidator: Warning - Conversation \(conversation.id) has future creation date")
        }
    }
    
    // Helper method to create a corrected conversation when dateCreated needs fixing
    func createCorrectedConversation(from conversation: Conversation) -> Conversation {
        let now = Date().timeIntervalSince1970
        let correctedDateCreated = min(conversation.dateCreated, now)
        let correctedLastModified = max(conversation.lastModified, correctedDateCreated)
        
        let cleanTitle = StringSafetyHelper.validateAndSanitizeText(conversation.title)
        var correctedConversation = Conversation(
            id: conversation.id,
            title: cleanTitle.isEmpty ? "Untitled Conversation" : cleanTitle,
            dateCreated: correctedDateCreated,
            modelType: conversation.modelType
        )
        correctedConversation.lastModified = correctedLastModified
        
        return correctedConversation
    }
    
    func cleanupMessages(_ messages: inout [Message]) {
        // Remove invalid messages
        messages = messages.compactMap { message in
            let validation = validateMessage(message)
            if validation.isValid {
                return message
            } else {
                print("ConversationValidator: Removing invalid message: \(message.id)")
                return nil
            }
        }
        
        // Sort by timestamp
        messages.sort { $0.timestamp < $1.timestamp }
        
        // Remove orphaned replies
        let validMessageIds = Set(messages.map { $0.id })
        for i in 0..<messages.count {
            if messages[i].isReply {
                if let originalId = messages[i].originalMessageID, !validMessageIds.contains(originalId) {
                    messages[i].clearReply()
                    print("ConversationValidator: Cleared orphaned reply for message: \(messages[i].id)")
                }
            }
        }
    }
    
    // MARK: - Batch Operations
    
    func validateAndCleanupAllConversations(_ conversations: inout [Conversation]) -> ValidationSummary {
        var totalIssues = 0
        var fixedIssues = 0
        
        for i in 0..<conversations.count {
            let validation = validateConversation(conversations[i])
            totalIssues += validation.issues.count
            
            if !validation.isValid {
                cleanupConversation(&conversations[i])
                fixedIssues += validation.issues.count
            }
        }
        
        return ValidationSummary(
            totalConversations: conversations.count,
            totalIssues: totalIssues,
            fixedIssues: fixedIssues
        )
    }
    
    func validateAndCleanupConversationHistory(_ conversationHistory: inout [String: [Message]]) -> ValidationSummary {
        var totalIssues = 0
        var fixedIssues = 0
        var totalMessages = 0
        
        for (conversationId, var messages) in conversationHistory {
            totalMessages += messages.count
            
            let validation = validateConversationHistory(messages)
            totalIssues += validation.issues.count
            
            if !validation.isValid {
                cleanupMessages(&messages)
                conversationHistory[conversationId] = messages
                fixedIssues += validation.issues.count
            }
        }
        
        return ValidationSummary(
            totalConversations: conversationHistory.count,
            totalMessages: totalMessages,
            totalIssues: totalIssues,
            fixedIssues: fixedIssues
        )
    }
}

// MARK: - Supporting Types

struct ValidationResult {
    let isValid: Bool
    let issues: [String]
}

struct ValidationSummary {
    let totalConversations: Int
    let totalMessages: Int?
    let totalIssues: Int
    let fixedIssues: Int
    
    init(totalConversations: Int, totalMessages: Int? = nil, totalIssues: Int, fixedIssues: Int) {
        self.totalConversations = totalConversations
        self.totalMessages = totalMessages
        self.totalIssues = totalIssues
        self.fixedIssues = fixedIssues
    }
    
    var hasIssues: Bool {
        return totalIssues > 0
    }
    
    var description: String {
        var desc = "Validated \(totalConversations) conversations"
        if let messages = totalMessages {
            desc += " with \(messages) messages"
        }
        desc += ". Found \(totalIssues) issues, fixed \(fixedIssues)."
        return desc
    }
}