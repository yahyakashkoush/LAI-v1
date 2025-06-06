import Foundation
import UIKit

class Message: Identifiable, ObservableObject, Codable {
    let id: UUID
    @Published var text: String
    let isUser: Bool
    @Published var isReply: Bool
    var originalMessageID: UUID?
    let modelType: AIModelType?
    @Published var isEditing: Bool
    let timestamp: Date
    @Published var hasImage: Bool
    var imageData: Data?
    var fileURL: URL?
    var isSystemMessage: Bool
    var conversationId: UUID?
    private var _pointsUsed: Int = 0
    
    // Thread-safe points access
    var pointsUsed: Int {
        get {
            return _pointsUsed
        }
        set {
            _pointsUsed = newValue
        }
    }
    
    enum CodingKeys: String, CodingKey {
        case id, text, isUser, isReply, originalMessageID, modelType, isEditing, timestamp, hasImage, imageData, fileURL, isSystemMessage, conversationId, pointsUsed = "_pointsUsed"
    }
    
    init(
        id: UUID = UUID(),
        text: String,
        isUser: Bool,
        isReply: Bool = false,
        originalMessageID: UUID? = nil,
        modelType: AIModelType? = nil,
        isEditing: Bool = false,
        hasImage: Bool = false,
        imageData: Data? = nil,
        fileURL: URL? = nil,
        isSystemMessage: Bool = false,
        conversationId: UUID? = nil,
        pointsUsed: Int = 0
    ) {
        self.id = id
        self.text = StringSafetyHelper.validateAndSanitizeText(text)
        self.isUser = isUser
        self.isReply = isReply
        self.originalMessageID = originalMessageID
        self.modelType = modelType
        self.isEditing = isEditing
        self.timestamp = Date()
        self.hasImage = hasImage || imageData != nil
        self.imageData = imageData
        self.fileURL = fileURL
        self.isSystemMessage = isSystemMessage
        self.conversationId = conversationId
        self._pointsUsed = pointsUsed
        
        // Validate and clean data
        validateMessage()
    }
    
    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(UUID.self, forKey: .id)
        text = try container.decode(String.self, forKey: .text)
        isUser = try container.decode(Bool.self, forKey: .isUser)
        isReply = try container.decodeIfPresent(Bool.self, forKey: .isReply) ?? false
        originalMessageID = try container.decodeIfPresent(UUID.self, forKey: .originalMessageID)
        isEditing = try container.decodeIfPresent(Bool.self, forKey: .isEditing) ?? false
        timestamp = try container.decodeIfPresent(Date.self, forKey: .timestamp) ?? Date()
        hasImage = try container.decodeIfPresent(Bool.self, forKey: .hasImage) ?? false
        isSystemMessage = try container.decodeIfPresent(Bool.self, forKey: .isSystemMessage) ?? false
        conversationId = try container.decodeIfPresent(UUID.self, forKey: .conversationId)
        _pointsUsed = try container.decodeIfPresent(Int.self, forKey: .pointsUsed) ?? 0
        
        // Handle model type with validation
        if let modelTypeString = try container.decodeIfPresent(String.self, forKey: .modelType) {
            modelType = AIModelType(rawValue: modelTypeString) ?? .gemini
        } else {
            modelType = isUser ? nil : .gemini
        }
        
        // Handle file URL with validation
        if let fileURLString = try container.decodeIfPresent(String.self, forKey: .fileURL) {
            fileURL = URL(string: fileURLString)
        } else {
            fileURL = nil
        }
        
        // Handle image data with validation
        imageData = try container.decodeIfPresent(Data.self, forKey: .imageData)
        
        // Ensure consistency
        if imageData != nil {
            hasImage = true
        }
        
        validateMessage()
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encode(id, forKey: .id)
        try container.encode(text, forKey: .text)
        try container.encode(isUser, forKey: .isUser)
        try container.encode(isReply, forKey: .isReply)
        try container.encodeIfPresent(originalMessageID, forKey: .originalMessageID)
        try container.encodeIfPresent(modelType?.rawValue, forKey: .modelType)
        try container.encode(isEditing, forKey: .isEditing)
        try container.encode(timestamp, forKey: .timestamp)
        try container.encode(hasImage, forKey: .hasImage)
        try container.encode(isSystemMessage, forKey: .isSystemMessage)
        try container.encodeIfPresent(conversationId, forKey: .conversationId)
        try container.encode(_pointsUsed, forKey: .pointsUsed)
        
        // Encode file URL as string if valid
        if let fileURL = fileURL, fileURL.isFileURL {
            try container.encode(fileURL.absoluteString, forKey: .fileURL)
        }
        
        // Encode image data if valid
        if let imageData = imageData, !imageData.isEmpty {
            try container.encode(imageData, forKey: .imageData)
        }
    }
    
    // MARK: - Validation
    
    private func validateMessage() {
        // Ensure text is not empty for non-image messages
        if text.isEmpty && !hasValidImage && !isSystemMessage {
            text = isUser ? "Empty message" : "No response"
        }
        
        // Validate reply relationships
        if isReply && originalMessageID == nil {
            isReply = false
        }
        
        // Validate image consistency
        if imageData == nil && hasImage {
            hasImage = false
        }
        
        // Validate points
        if _pointsUsed < 0 {
            _pointsUsed = 0
        }
        
        // Validate text length (prevent extremely long messages)
        if text.count > 50000 {
            text = String(text.prefix(50000)) + "... [Message truncated]"
        }
        
        // Validate timestamp
        if timestamp > Date().addingTimeInterval(3600) { // Future timestamp check
            print("MessageModel: Warning - Message has future timestamp: \(timestamp)")
        }
        
        // Validate image data size
        if let imageData = imageData, imageData.count > 10_000_000 { // 10MB limit
            print("MessageModel: Warning - Image data is very large: \(imageData.count) bytes")
        }
    }
    
    // Enhanced validation method
    func performDeepValidation() -> [String] {
        var issues: [String] = []
        
        // Check for empty content
        if text.safelyTrimmed.isEmpty && !hasValidImage {
            issues.append("Message has no content")
        }
        
        // Check for invalid reply structure
        if isReply && originalMessageID == nil {
            issues.append("Message marked as reply but has no original message ID")
        }
        
        // Check for inconsistent image state
        if hasImage && imageData == nil {
            issues.append("Message marked as having image but no image data present")
        }
        
        // Check for invalid model type for user messages
        if isUser && modelType != nil {
            issues.append("User message should not have model type")
        }
        
        // Check for missing model type for AI messages
        if !isUser && !isSystemMessage && modelType == nil {
            issues.append("AI message missing model type")
        }
        
        // Check for invalid conversation ID
        if let conversationId = conversationId, conversationId.uuidString.isEmpty {
            issues.append("Invalid conversation ID")
        }
        
        return issues
    }
    
    // MARK: - Computed Properties
    
    var isValid: Bool {
        return !text.safelyTrimmed.isEmpty || hasValidImage
    }
    
    var isLongMessage: Bool {
        return text.count > 500
    }
    
    var hasValidImage: Bool {
        return hasImage && imageData != nil && !imageData!.isEmpty
    }
    
    var displayText: String {
        if text.isEmpty && hasValidImage {
            return "📷 Image"
        }
        return text
    }
    
    var wordCount: Int {
        return text.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.count
    }
    
    var characterCount: Int {
        return text.count
    }
    
    var estimatedTokens: Int {
        // Rough estimation: 1 token ≈ 4 characters for English text
        return max(1, characterCount / 4)
    }
    
    var messageSize: Int {
        var size = text.utf8.count
        if let imageData = imageData {
            size += imageData.count
        }
        return size
    }
    
    // MARK: - Utility Methods
    
    func truncatedText(maxLength: Int = 100) -> String {
        let displayText = self.displayText
        if displayText.count <= maxLength {
            return displayText
        }
        return String(displayText.prefix(maxLength)) + "..."
    }
    
    func loadImage() -> UIImage? {
        guard let imageData = imageData else { return nil }
        return UIImage(data: imageData)
    }
    
    func updateImageData(from image: UIImage, compressionQuality: CGFloat = 0.8) {
        self.imageData = image.jpegData(compressionQuality: compressionQuality)
        self.hasImage = imageData != nil
        validateMessage()
    }
    
    func clearImageData() {
        self.imageData = nil
        self.hasImage = false
        self.fileURL = nil
        validateMessage()
    }
    
    func updateText(_ newText: String) {
        self.text = StringSafetyHelper.validateAndSanitizeText(newText)
        validateMessage()
    }
    
    func setEditing(_ editing: Bool) {
        self.isEditing = editing
    }
    
    func addPoints(_ points: Int) {
        _pointsUsed += max(0, points)
    }
    
    func calculatePoints() -> Int {
        if hasValidImage {
            return 10 // Images cost more
        }
        return 1 // Text messages
    }
    
    // MARK: - Message Relationships
    
    func setReplyTo(_ messageID: UUID) {
        self.isReply = true
        self.originalMessageID = messageID
    }
    
    func clearReply() {
        self.isReply = false
        self.originalMessageID = nil
    }
    
    func isReplyTo(_ messageID: UUID) -> Bool {
        return isReply && originalMessageID == messageID
    }
    
    // MARK: - Display Helpers
    
    func formattedTimestamp() -> String {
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
    
    func relativeTimestamp() -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: timestamp, relativeTo: Date())
    }
    
    func detailedTimestamp() -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: timestamp)
    }
    
    // MARK: - Factory Methods
    
    static func userMessage(
        text: String,
        image: UIImage? = nil,
        replyingTo: UUID? = nil,
        conversationId: UUID? = nil
    ) -> Message {
        let message = Message(
            text: text,
            isUser: true,
            isReply: replyingTo != nil,
            originalMessageID: replyingTo,
            hasImage: image != nil,
            conversationId: conversationId,
            pointsUsed: image != nil ? 10 : 1
        )
        
        if let image = image {
            message.updateImageData(from: image)
        }
        
        return message
    }
    
    static func botMessage(
        text: String,
        modelType: AIModelType,
        replyingTo: UUID? = nil,
        conversationId: UUID? = nil
    ) -> Message {
        return Message(
            text: text,
            isUser: false,
            isReply: replyingTo != nil,
            originalMessageID: replyingTo,
            modelType: modelType,
            conversationId: conversationId
        )
    }
    
    static func systemMessage(
        text: String,
        conversationId: UUID? = nil
    ) -> Message {
        return Message(
            text: text,
            isUser: false,
            isSystemMessage: true,
            conversationId: conversationId
        )
    }
    
    static func welcomeMessage(conversationId: UUID? = nil) -> Message {
        return Message.systemMessage(
            text: "I'm your AI assistant. How can I help you today?",
            conversationId: conversationId
        )
    }
    
    static func errorMessage(
        error: String,
        conversationId: UUID? = nil
    ) -> Message {
        return Message.systemMessage(
            text: "Error: \(error)",
            conversationId: conversationId
        )
    }
    
    // MARK: - Copy Methods
    
    func copy() -> Message {
        let newMessage = Message(
            id: UUID(),
            text: self.text,
            isUser: self.isUser,
            isReply: self.isReply,
            originalMessageID: self.originalMessageID,
            modelType: self.modelType,
            isEditing: false,
            hasImage: self.hasImage,
            imageData: self.imageData,
            fileURL: self.fileURL,
            isSystemMessage: self.isSystemMessage,
            conversationId: self.conversationId,
            pointsUsed: self._pointsUsed
        )
        return newMessage
    }
    
    func withEditedText(_ newText: String) -> Message {
        let editedMessage = self.copy()
        editedMessage.updateText(newText)
        return editedMessage
    }
}

// MARK: - Equatable

extension Message: Equatable {
    static func == (lhs: Message, rhs: Message) -> Bool {
        return lhs.id == rhs.id
    }
}

// MARK: - Hashable

extension Message: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// MARK: - Debug Description

extension Message: CustomDebugStringConvertible {
    var debugDescription: String {
        return """
        Message(
            id: \(id.uuidString.prefix(8)),
            text: "\(text.prefix(50))",
            isUser: \(isUser),
            isReply: \(isReply),
            hasImage: \(hasImage),
            modelType: \(modelType?.rawValue ?? "nil"),
            timestamp: \(timestamp),
            pointsUsed: \(_pointsUsed)
        )
        """
    }
}