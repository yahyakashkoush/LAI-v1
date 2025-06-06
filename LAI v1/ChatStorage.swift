import Foundation
import SwiftUI

// A class to manage chat persistence with improved error handling and performance
class ChatStorage: ObservableObject {
    static let shared = ChatStorage()
    
    @Published var conversationHistory: [String: [Message]] = [:]  // Usamos String como clave (UUID.uuidString)
    let fileManager = FileManager.default
    let documentsDirectory: URL
    let conversationsFile: URL
    let backupFile: URL
    
    // Thread safety
    private let storageQueue = DispatchQueue(label: "chat.storage", qos: .utility)
    private let maxConversationsInMemory = 50
    private var saveTimer: Timer?
    
    init() {
        // Get the documents directory
        documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        conversationsFile = documentsDirectory.appendingPathComponent("conversations.json")
        backupFile = documentsDirectory.appendingPathComponent("conversations_backup.json")
        
        // Load saved conversations
        loadConversations()
        
        // Setup auto-save timer
        setupAutoSave()
    }
    
    deinit {
        saveTimer?.invalidate()
    }
    
    // MARK: - Auto-save functionality
    private func setupAutoSave() {
        saveTimer = Timer.scheduledTimer(withTimeInterval: 30.0, repeats: true) { [weak self] _ in
            self?.saveAllConversationsAsync()
        }
    }
    
    // Save a specific conversation with validation
    func saveConversation(id: String, messages: [Message]) {
        // Validate ID first
        guard StringSafetyHelper.isStringSafeForProcessing(id) else {
            print("ChatStorage: Invalid conversation ID, skipping save: \(id)")
            return
        }
        
        // Validate messages before saving
        let validatedMessages = messages.compactMap { message -> Message? in
            guard message.isValid else {
                print("ChatStorage: Skipping invalid message: \(message.id)")
                return nil
            }
            
            // Additional safety check for message text
            if !StringSafetyHelper.isStringSafeForProcessing(message.text) {
                print("ChatStorage: Message contains unsafe text, sanitizing: \(message.id)")
                message.updateText(message.text) // This will sanitize the text
            }
            
            return message
        }
        
        conversationHistory[id] = validatedMessages
        
        // Manage memory by keeping only recent conversations in memory
        manageMemoryUsage()
        
        // Schedule save operation
        scheduleAsyncSave()
    }
    
    // Save a specific conversation with UUID
    func saveConversation(id: UUID, messages: [Message]) {
        saveConversation(id: id.uuidString, messages: messages)
    }
    
    // Get a specific conversation with lazy loading
    func getConversation(id: String) -> [Message] {
        // Check if conversation is in memory
        if let messages = conversationHistory[id] {
            return messages
        }
        
        // Try to load from disk if not in memory
        return loadConversationFromDisk(id: id)
    }
    
    // Get a specific conversation with UUID
    func getConversation(id: UUID) -> [Message] {
        return getConversation(id: id.uuidString)
    }
    
    // Async version for better performance
    func getConversation(id: UUID) async -> [Message] {
        return await withCheckedContinuation { continuation in
            storageQueue.async {
                let messages = self.getConversation(id: id)
                continuation.resume(returning: messages)
            }
        }
    }
    
    // Delete a specific conversation
    func deleteConversation(id: String) {
        conversationHistory.removeValue(forKey: id)
        saveAllConversations()
    }
    
    // Delete a specific conversation with UUID
    func deleteConversation(id: UUID) {
        deleteConversation(id: id.uuidString)
    }
    
    // Get all conversation IDs
    func getAllConversationIDs() -> [String] {
        return Array(conversationHistory.keys).sorted()
    }
    
    // Get all conversation IDs as UUIDs
    func getAllConversationUUIDs() -> [UUID] {
        return getAllConversationIDs().compactMap { UUID(uuidString: $0) }
    }
    
    // Create a new conversation and return its ID
    func createNewConversation() -> String {
        let newId = UUID().uuidString
        conversationHistory[newId] = []
        saveAllConversations()
        return newId
    }
    
    // Create a new conversation and return its UUID
    func createNewConversationUUID() -> UUID {
        let newId = UUID()
        conversationHistory[newId.uuidString] = []
        saveAllConversations()
        return newId
    }
    
    // MARK: - Memory Management
    private func manageMemoryUsage() {
        guard conversationHistory.count > maxConversationsInMemory else { return }
        
        // Keep only the most recently accessed conversations in memory
        let sortedKeys = conversationHistory.keys.sorted { key1, key2 in
            let messages1 = conversationHistory[key1] ?? []
            let messages2 = conversationHistory[key2] ?? []
            let lastModified1 = messages1.last?.timestamp ?? Date.distantPast
            let lastModified2 = messages2.last?.timestamp ?? Date.distantPast
            return lastModified1 > lastModified2
        }
        
        let keysToRemove = Array(sortedKeys.dropFirst(maxConversationsInMemory))
        for key in keysToRemove {
            conversationHistory.removeValue(forKey: key)
        }
        
        print("ChatStorage: Managed memory usage, removed \(keysToRemove.count) conversations from memory")
    }
    
    // MARK: - Async Save Operations
    private var pendingSave = false
    
    private func scheduleAsyncSave() {
        guard !pendingSave else { return }
        pendingSave = true
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.saveAllConversationsAsync()
        }
    }
    
    private func saveAllConversationsAsync() {
        storageQueue.async {
            self.saveAllConversations()
            DispatchQueue.main.async {
                self.pendingSave = false
            }
        }
    }
    
    // Save all conversations to disk with backup and error recovery
    func saveAllConversations() {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            
            // Create a codable representation of the conversation history
            var codableConversations: [String: [Message]] = [:]
            
            for (key, messages) in conversationHistory {
                codableConversations[key] = messages
            }
            
            let data = try encoder.encode(codableConversations)
            
            // Create backup before saving
            if fileManager.fileExists(atPath: conversationsFile.path) {
                try? fileManager.copyItem(at: conversationsFile, to: backupFile)
            }
            
            // Atomic write operation
            let tempFile = conversationsFile.appendingPathExtension("tmp")
            try data.write(to: tempFile)
            _ = try fileManager.replaceItem(at: conversationsFile, withItemAt: tempFile, backupItemName: nil, options: [], resultingItemURL: nil)
            
            print("ChatStorage: Successfully saved \(codableConversations.count) conversations")
            
        } catch {
            print("Error saving conversations: \(error.localizedDescription)")
            // Try to restore from backup if save failed
            restoreFromBackup()
        }
    }
    
    // MARK: - Backup and Recovery
    private func restoreFromBackup() {
        guard fileManager.fileExists(atPath: backupFile.path) else {
            print("ChatStorage: No backup file available for recovery")
            return
        }
        
        do {
            try fileManager.copyItem(at: backupFile, to: conversationsFile)
            print("ChatStorage: Successfully restored from backup")
        } catch {
            print("ChatStorage: Failed to restore from backup: \(error.localizedDescription)")
        }
    }
    
    // Load conversation from disk (for lazy loading)
    private func loadConversationFromDisk(id: String) -> [Message] {
        guard fileManager.fileExists(atPath: conversationsFile.path) else {
            return []
        }
        
        do {
            let data = try Data(contentsOf: conversationsFile)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let allConversations = try decoder.decode([String: [Message]].self, from: data)
            
            let messages = allConversations[id] ?? []
            // Cache in memory for future access
            conversationHistory[id] = messages
            return messages
        } catch {
            print("Error loading conversation \(id) from disk: \(error.localizedDescription)")
            return []
        }
    }
    
    // Load all conversations from disk with improved error handling and validation
    func loadConversations() {
        guard fileManager.fileExists(atPath: conversationsFile.path) else {
            // File doesn't exist yet, no conversations to load
            print("ChatStorage: No conversations file found, starting fresh")
            return
        }
        
        do {
            let data = try Data(contentsOf: conversationsFile)
            
            // Validate data integrity before decoding
            guard data.count > 0 && data.count < 100_000_000 else { // 100MB limit
                print("ChatStorage: Data file is invalid size: \(data.count) bytes")
                throw NSError(domain: "ChatStorage", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid data size"])
            }
            
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            
            var loadedConversations = try decoder.decode([String: [Message]].self, from: data)
            
            // Validate conversation IDs and sanitize data
            var sanitizedConversations: [String: [Message]] = [:]
            for (conversationId, messages) in loadedConversations {
                // Validate conversation ID
                guard StringSafetyHelper.isStringSafeForProcessing(conversationId) else {
                    print("ChatStorage: Skipping conversation with invalid ID: \(conversationId)")
                    continue
                }
                
                // Validate and sanitize messages
                let validMessages = messages.compactMap { message -> Message? in
                    if !StringSafetyHelper.isStringSafeForProcessing(message.text) {
                        print("ChatStorage: Sanitizing message with invalid text: \(message.id)")
                        message.updateText(message.text) // This will sanitize
                        return message.isValid ? message : nil
                    }
                    return message.isValid ? message : nil
                }
                
                if !validMessages.isEmpty {
                    sanitizedConversations[conversationId] = validMessages
                }
            }
            
            loadedConversations = sanitizedConversations
            
            // Validate and cleanup loaded conversations
            let validator = ConversationValidator.shared
            let validationSummary = validator.validateAndCleanupConversationHistory(&loadedConversations)
            
            print("ChatStorage: \(validationSummary.description)")
            
            // Remove completely empty conversations
            loadedConversations = loadedConversations.filter { !$0.value.isEmpty }
            
            conversationHistory = loadedConversations
            print("ChatStorage: Successfully loaded \(loadedConversations.count) conversations")
            
            // If we fixed issues, save the cleaned data
            if validationSummary.fixedIssues > 0 {
                print("ChatStorage: Saving cleaned conversation data...")
                saveAllConversations()
            }
            
        } catch {
            print("Error loading conversations: \(error.localizedDescription)")
            
            // Try to load from backup
            if fileManager.fileExists(atPath: backupFile.path) {
                print("ChatStorage: Attempting to load from backup...")
                do {
                    let backupData = try Data(contentsOf: backupFile)
                    let decoder = JSONDecoder()
                    decoder.dateDecodingStrategy = .iso8601
                    var backupConversations = try decoder.decode([String: [Message]].self, from: backupData)
                    
                    // Validate backup data too
                    let validator = ConversationValidator.shared
                    let backupValidation = validator.validateAndCleanupConversationHistory(&backupConversations)
                    
                    conversationHistory = backupConversations
                    print("ChatStorage: Successfully loaded from backup - \(backupValidation.description)")
                } catch {
                    print("ChatStorage: Failed to load from backup: \(error.localizedDescription)")
                    conversationHistory = [:]
                }
            } else {
                conversationHistory = [:]
            }
        }
    }
    
    // Este método ha sido eliminado porque era una duplicación
    // de la función createNewConversation() definida anteriormente
}

// Extension to ensure Color is Codable for saving
extension Color: Codable {
    enum CodingKeys: String, CodingKey {
        case red, green, blue, opacity
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let r = try container.decode(Double.self, forKey: .red)
        let g = try container.decode(Double.self, forKey: .green)
        let b = try container.decode(Double.self, forKey: .blue)
        let o = try container.decode(Double.self, forKey: .opacity)
        
        self.init(red: r, green: g, blue: b, opacity: o)
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        // Default values if the color can't be represented in RGB
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var o: CGFloat = 0
        
        #if canImport(UIKit)
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &o)
        #endif
        
        try container.encode(r, forKey: .red)
        try container.encode(g, forKey: .green)
        try container.encode(b, forKey: .blue)
        try container.encode(o, forKey: .opacity)
    }
}

// Helper class for image data encoding/decoding
class ImageCodingHelper {
    // Encode an UIImage to Data
    static func encodeImage(_ image: UIImage) -> Data? {
        return image.jpegData(compressionQuality: 0.7)
    }
    
    // Decode Data to UIImage
    static func decodeImage(from data: Data) -> UIImage? {
        return UIImage(data: data)
    }
}
