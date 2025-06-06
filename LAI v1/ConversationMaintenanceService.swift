import Foundation
import Combine

// MARK: - Conversation Maintenance Service
class ConversationMaintenanceService: ObservableObject {
    static let shared = ConversationMaintenanceService()
    
    @Published var isPerformingMaintenance = false
    @Published var lastMaintenanceDate: Date?
    
    private let chatStorage = ChatStorage.shared
    private let validator = ConversationValidator.shared
    private var maintenanceTimer: Timer?
    
    // Maintenance settings
    private let maintenanceInterval: TimeInterval = 24 * 60 * 60 // 24 hours
    private let maxConversationAge: TimeInterval = 90 * 24 * 60 * 60 // 90 days
    private let maxMessagesPerConversation = 5000
    
    private init() {
        loadLastMaintenanceDate()
        schedulePeriodicMaintenance()
    }
    
    deinit {
        maintenanceTimer?.invalidate()
    }
    
    // MARK: - Public Methods
    
    func performMaintenanceIfNeeded() {
        guard !isPerformingMaintenance else { return }
        
        let now = Date()
        if let lastMaintenance = lastMaintenanceDate {
            guard now.timeIntervalSince(lastMaintenance) > maintenanceInterval else {
                print("ConversationMaintenance: Maintenance not needed yet")
                return
            }
        }
        
        performMaintenance()
    }
    
    func performMaintenance() {
        guard !isPerformingMaintenance else { return }
        
        print("ConversationMaintenance: Starting maintenance...")
        isPerformingMaintenance = true
        
        Task {
            await performMaintenanceAsync()
            
            await MainActor.run {
                self.isPerformingMaintenance = false
                self.lastMaintenanceDate = Date()
                self.saveLastMaintenanceDate()
                print("ConversationMaintenance: Maintenance completed")
            }
        }
    }
    
    func getMaintenanceReport() -> MaintenanceReport {
        let conversationIds = chatStorage.getAllConversationIDs()
        var totalMessages = 0
        var oldConversations = 0
        var largeConversations = 0
        var corruptedConversations = 0
        
        let cutoffDate = Date().addingTimeInterval(-maxConversationAge)
        
        for id in conversationIds {
            let messages = chatStorage.getConversation(id: id)
            totalMessages += messages.count
            
            // Check age
            if let firstMessage = messages.first,
               firstMessage.timestamp < cutoffDate {
                oldConversations += 1
            }
            
            // Check size
            if messages.count > maxMessagesPerConversation {
                largeConversations += 1
            }
            
            // Check corruption
            let validation = validator.validateConversationHistory(messages)
            if !validation.isValid {
                corruptedConversations += 1
            }
        }
        
        return MaintenanceReport(
            totalConversations: conversationIds.count,
            totalMessages: totalMessages,
            oldConversations: oldConversations,
            largeConversations: largeConversations,
            corruptedConversations: corruptedConversations,
            lastMaintenanceDate: lastMaintenanceDate
        )
    }
    
    // MARK: - Private Methods
    
    private func performMaintenanceAsync() async {
        print("ConversationMaintenance: Running async maintenance tasks...")
        
        // 1. Validate and cleanup all conversations
        await validateAndCleanupConversations()
        
        // 2. Archive old conversations
        await archiveOldConversations()
        
        // 3. Compress large conversations
        await compressLargeConversations()
        
        // 4. Optimize storage
        await optimizeStorage()
        
        // 5. Create backup
        await createMaintenanceBackup()
    }
    
    private func validateAndCleanupConversations() async {
        print("ConversationMaintenance: Validating conversations...")
        
        let conversationIds = chatStorage.getAllConversationIDs()
        var cleanedCount = 0
        
        for id in conversationIds {
            var messages = chatStorage.getConversation(id: id)
            let originalCount = messages.count
            
            validator.cleanupMessages(&messages)
            
            if messages.count != originalCount {
                chatStorage.saveConversation(id: id, messages: messages)
                cleanedCount += 1
                print("ConversationMaintenance: Cleaned conversation \(id)")
            }
        }
        
        print("ConversationMaintenance: Cleaned \(cleanedCount) conversations")
    }
    
    private func archiveOldConversations() async {
        print("ConversationMaintenance: Archiving old conversations...")
        
        let cutoffDate = Date().addingTimeInterval(-maxConversationAge)
        let conversationIds = chatStorage.getAllConversationIDs()
        var archivedCount = 0
        
        for id in conversationIds {
            let messages = chatStorage.getConversation(id: id)
            
            if let lastMessage = messages.last,
               lastMessage.timestamp < cutoffDate {
                
                // Archive conversation (move to archive storage)
                await archiveConversation(id: id, messages: messages)
                
                // Remove from main storage
                chatStorage.deleteConversation(id: id)
                archivedCount += 1
            }
        }
        
        print("ConversationMaintenance: Archived \(archivedCount) old conversations")
    }
    
    private func compressLargeConversations() async {
        print("ConversationMaintenance: Compressing large conversations...")
        
        let conversationIds = chatStorage.getAllConversationIDs()
        var compressedCount = 0
        
        for id in conversationIds {
            var messages = chatStorage.getConversation(id: id)
            
            if messages.count > maxMessagesPerConversation {
                // Keep first few messages, recent messages, and compress middle
                let keepFirst = 10
                let keepLast = 100
                
                if messages.count > keepFirst + keepLast {
                    let firstMessages = Array(messages.prefix(keepFirst))
                    let lastMessages = Array(messages.suffix(keepLast))
                    
                    // Create summary of compressed messages
                    let compressedMessages = Array(messages.dropFirst(keepFirst).dropLast(keepLast))
                    let summaryText = createConversationSummary(compressedMessages)
                    
                    let summaryMessage = Message.systemMessage(
                        text: "[Conversation Summary: \(compressedMessages.count) messages compressed] \(summaryText)"
                    )
                    
                    messages = firstMessages + [summaryMessage] + lastMessages
                    chatStorage.saveConversation(id: id, messages: messages)
                    compressedCount += 1
                }
            }
        }
        
        print("ConversationMaintenance: Compressed \(compressedCount) large conversations")
    }
    
    private func optimizeStorage() async {
        print("ConversationMaintenance: Optimizing storage...")
        
        // Force save all conversations to optimize file structure
        chatStorage.saveAllConversations()
        
        // Clean up temporary files
        cleanupTemporaryFiles()
    }
    
    private func createMaintenanceBackup() async {
        print("ConversationMaintenance: Creating maintenance backup...")
        
        let backupDir = chatStorage.documentsDirectory.appendingPathComponent("maintenance_backups")
        
        do {
            if !chatStorage.fileManager.fileExists(atPath: backupDir.path) {
                try chatStorage.fileManager.createDirectory(at: backupDir, withIntermediateDirectories: true)
            }
            
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
            let timestamp = dateFormatter.string(from: Date())
            
            let backupFile = backupDir.appendingPathComponent("conversations_\(timestamp).json")
            try chatStorage.fileManager.copyItem(at: chatStorage.conversationsFile, to: backupFile)
            
            // Keep only last 5 backups
            cleanupOldBackups(in: backupDir)
            
            print("ConversationMaintenance: Backup created at \(backupFile.lastPathComponent)")
        } catch {
            print("ConversationMaintenance: Failed to create backup: \(error)")
        }
    }
    
    // MARK: - Helper Methods
    
    private func archiveConversation(id: String, messages: [Message]) async {
        let archiveDir = chatStorage.documentsDirectory.appendingPathComponent("archived_conversations")
        
        do {
            if !chatStorage.fileManager.fileExists(atPath: archiveDir.path) {
                try chatStorage.fileManager.createDirectory(at: archiveDir, withIntermediateDirectories: true)
            }
            
            let archiveFile = archiveDir.appendingPathComponent("\(id).json")
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            
            let data = try encoder.encode(messages)
            try data.write(to: archiveFile)
            
            print("ConversationMaintenance: Archived conversation \(id)")
        } catch {
            print("ConversationMaintenance: Failed to archive conversation \(id): \(error)")
        }
    }
    
    private func createConversationSummary(_ messages: [Message]) -> String {
        let userMessages = messages.filter { $0.isUser }
        let aiMessages = messages.filter { !$0.isUser && !$0.isSystemMessage }
        
        let topics = extractTopics(from: messages)
        let topicsText = topics.isEmpty ? "General discussion" : topics.joined(separator: ", ")
        
        return "Topics discussed: \(topicsText). \(userMessages.count) user messages, \(aiMessages.count) AI responses."
    }
    
    private func extractTopics(from messages: [Message]) -> [String] {
        var topics: Set<String> = []
        
        for message in messages {
            let text = message.text.lowercased()
            
            // Simple keyword extraction
            if text.contains("code") || text.contains("programming") {
                topics.insert("Programming")
            }
            if text.contains("design") || text.contains("ui") {
                topics.insert("Design")
            }
            if text.contains("data") || text.contains("analysis") {
                topics.insert("Data Analysis")
            }
            if message.hasValidImage {
                topics.insert("Image Analysis")
            }
        }
        
        return Array(topics)
    }
    
    private func cleanupTemporaryFiles() {
        let tempDir = chatStorage.documentsDirectory.appendingPathComponent("temp")
        
        do {
            if chatStorage.fileManager.fileExists(atPath: tempDir.path) {
                let contents = try chatStorage.fileManager.contentsOfDirectory(at: tempDir, includingPropertiesForKeys: nil)
                
                for file in contents {
                    try chatStorage.fileManager.removeItem(at: file)
                }
                
                print("ConversationMaintenance: Cleaned up \(contents.count) temporary files")
            }
        } catch {
            print("ConversationMaintenance: Failed to cleanup temp files: \(error)")
        }
    }
    
    private func cleanupOldBackups(in directory: URL) {
        do {
            let contents = try chatStorage.fileManager.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: [.creationDateKey],
                options: .skipsHiddenFiles
            )
            
            let sortedFiles = contents.sorted { file1, file2 in
                let date1 = (try? file1.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? Date.distantPast
                let date2 = (try? file2.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? Date.distantPast
                return date1 > date2
            }
            
            // Keep only the 5 most recent backups
            for file in sortedFiles.dropFirst(5) {
                try chatStorage.fileManager.removeItem(at: file)
            }
        } catch {
            print("ConversationMaintenance: Failed to cleanup old backups: \(error)")
        }
    }
    
    private func schedulePeriodicMaintenance() {
        maintenanceTimer = Timer.scheduledTimer(withTimeInterval: maintenanceInterval, repeats: true) { [weak self] _ in
            self?.performMaintenanceIfNeeded()
        }
    }
    
    private func loadLastMaintenanceDate() {
        let key = "lastMaintenanceDate"
        if let timestamp = UserDefaults.standard.object(forKey: key) as? TimeInterval {
            lastMaintenanceDate = Date(timeIntervalSince1970: timestamp)
        }
    }
    
    private func saveLastMaintenanceDate() {
        let key = "lastMaintenanceDate"
        if let date = lastMaintenanceDate {
            UserDefaults.standard.set(date.timeIntervalSince1970, forKey: key)
        }
    }
}

// MARK: - Supporting Types

struct MaintenanceReport {
    let totalConversations: Int
    let totalMessages: Int
    let oldConversations: Int
    let largeConversations: Int
    let corruptedConversations: Int
    let lastMaintenanceDate: Date?
    
    var needsMaintenance: Bool {
        return oldConversations > 0 || largeConversations > 0 || corruptedConversations > 0
    }
    
    var description: String {
        var desc = "Conversations: \(totalConversations), Messages: \(totalMessages)"
        if needsMaintenance {
            desc += "\nIssues: \(oldConversations) old, \(largeConversations) large, \(corruptedConversations) corrupted"
        }
        if let lastMaintenance = lastMaintenanceDate {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            desc += "\nLast maintenance: \(formatter.string(from: lastMaintenance))"
        }
        return desc
    }
}