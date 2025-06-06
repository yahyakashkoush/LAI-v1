import Foundation
import SwiftUI

// MARK: - Error Recovery Service
class ErrorRecoveryService: ObservableObject {
    static let shared = ErrorRecoveryService()
    
    @Published var isRecovering = false
    @Published var recoveryProgress: Double = 0.0
    @Published var recoveryMessage = ""
    
    private let chatStorage = ChatStorage.shared
    private let validator = ConversationValidator.shared
    
    private init() {}
    
    // MARK: - Recovery Methods
    
    func attemptFullRecovery() async -> RecoveryResult {
        await MainActor.run {
            isRecovering = true
            recoveryProgress = 0.0
            recoveryMessage = "Starting recovery process..."
        }
        
        var recoveredConversations = 0
        var recoveredMessages = 0
        var errors: [String] = []
        
        do {
            // Step 1: Backup current state
            await updateProgress(0.1, "Creating backup...")
            try await createEmergencyBackup()
            
            // Step 2: Validate and recover from main storage
            await updateProgress(0.3, "Validating main storage...")
            let mainResult = await recoverFromMainStorage()
            recoveredConversations += mainResult.conversations
            recoveredMessages += mainResult.messages
            errors.append(contentsOf: mainResult.errors)
            
            // Step 3: Recover from backup if needed
            if recoveredConversations == 0 {
                await updateProgress(0.5, "Attempting backup recovery...")
                let backupResult = await recoverFromBackup()
                recoveredConversations += backupResult.conversations
                recoveredMessages += backupResult.messages
                errors.append(contentsOf: backupResult.errors)
            }
            
            // Step 4: Recover from archives
            await updateProgress(0.7, "Checking archived conversations...")
            let archiveResult = await recoverFromArchives()
            recoveredConversations += archiveResult.conversations
            recoveredMessages += archiveResult.messages
            errors.append(contentsOf: archiveResult.errors)
            
            // Step 5: Final validation and cleanup
            await updateProgress(0.9, "Final validation...")
            await performFinalValidation()
            
            await updateProgress(1.0, "Recovery complete")
            
        } catch {
            errors.append("Recovery failed: \(error.localizedDescription)")
        }
        
        await MainActor.run {
            isRecovering = false
        }
        
        return RecoveryResult(
            success: recoveredConversations > 0,
            conversationsRecovered: recoveredConversations,
            messagesRecovered: recoveredMessages,
            errors: errors
        )
    }
    
    func recoverSpecificConversation(id: String) async -> Bool {
        print("ErrorRecovery: Attempting to recover conversation \(id)")
        
        // Try multiple recovery sources
        let sources: [(String, () async -> [Message]?)] = [
            ("main storage", { await self.tryRecoverFromMainStorage(id: id) }),
            ("backup", { await self.tryRecoverFromBackup(id: id) }),
            ("archive", { await self.tryRecoverFromArchive(id: id) }),
            ("temporary files", { await self.tryRecoverFromTempFiles(id: id) })
        ]
        
        for (sourceName, recoveryMethod) in sources {
            if let messages = await recoveryMethod(), !messages.isEmpty {
                print("ErrorRecovery: Recovered conversation \(id) from \(sourceName)")
                
                // Validate and save recovered messages
                var validatedMessages = messages
                validator.cleanupMessages(&validatedMessages)
                
                if !validatedMessages.isEmpty {
                    chatStorage.saveConversation(id: id, messages: validatedMessages)
                    return true
                }
            }
        }
        
        print("ErrorRecovery: Failed to recover conversation \(id)")
        return false
    }
    
    func diagnoseAndRepair() async -> DiagnosticReport {
        print("ErrorRecovery: Starting diagnostic and repair...")
        
        var issues: [String] = []
        var repairs: [String] = []
        
        // Check storage integrity
        let storageIssues = await checkStorageIntegrity()
        issues.append(contentsOf: storageIssues)
        
        // Check conversation consistency
        let consistencyIssues = await checkConversationConsistency()
        issues.append(contentsOf: consistencyIssues)
        
        // Attempt repairs
        if !issues.isEmpty {
            let repairResults = await performAutomaticRepairs(for: issues)
            repairs.append(contentsOf: repairResults)
        }
        
        return DiagnosticReport(
            issues: issues,
            repairs: repairs,
            timestamp: Date()
        )
    }
    
    // MARK: - Private Recovery Methods
    
    private func createEmergencyBackup() async throws {
        let backupDir = chatStorage.documentsDirectory.appendingPathComponent("emergency_backups")
        
        if !chatStorage.fileManager.fileExists(atPath: backupDir.path) {
            try chatStorage.fileManager.createDirectory(at: backupDir, withIntermediateDirectories: true)
        }
        
        let timestamp = ISO8601DateFormatter().string(from: Date())
        let backupFile = backupDir.appendingPathComponent("emergency_\(timestamp).json")
        
        if chatStorage.fileManager.fileExists(atPath: chatStorage.conversationsFile.path) {
            try chatStorage.fileManager.copyItem(at: chatStorage.conversationsFile, to: backupFile)
            print("ErrorRecovery: Emergency backup created at \(backupFile.lastPathComponent)")
        }
    }
    
    private func recoverFromMainStorage() async -> PartialRecoveryResult {
        var conversations = 0
        var messages = 0
        var errors: [String] = []
        
        do {
            if chatStorage.fileManager.fileExists(atPath: chatStorage.conversationsFile.path) {
                let data = try Data(contentsOf: chatStorage.conversationsFile)
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                
                let loadedConversations = try decoder.decode([String: [Message]].self, from: data)
                
                for (id, messageList) in loadedConversations {
                    var validatedMessages = messageList
                    validator.cleanupMessages(&validatedMessages)
                    
                    if !validatedMessages.isEmpty {
                        chatStorage.conversationHistory[id] = validatedMessages
                        conversations += 1
                        messages += validatedMessages.count
                    } else {
                        errors.append("Conversation \(id) had no valid messages")
                    }
                }
            }
        } catch {
            errors.append("Failed to recover from main storage: \(error.localizedDescription)")
        }
        
        return PartialRecoveryResult(conversations: conversations, messages: messages, errors: errors)
    }
    
    private func recoverFromBackup() async -> PartialRecoveryResult {
        var conversations = 0
        var messages = 0
        var errors: [String] = []
        
        do {
            if chatStorage.fileManager.fileExists(atPath: chatStorage.backupFile.path) {
                let data = try Data(contentsOf: chatStorage.backupFile)
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                
                let backupConversations = try decoder.decode([String: [Message]].self, from: data)
                
                for (id, messageList) in backupConversations {
                    // Only recover if not already in main storage
                    if chatStorage.conversationHistory[id] == nil {
                        var validatedMessages = messageList
                        validator.cleanupMessages(&validatedMessages)
                        
                        if !validatedMessages.isEmpty {
                            chatStorage.conversationHistory[id] = validatedMessages
                            conversations += 1
                            messages += validatedMessages.count
                        }
                    }
                }
            }
        } catch {
            errors.append("Failed to recover from backup: \(error.localizedDescription)")
        }
        
        return PartialRecoveryResult(conversations: conversations, messages: messages, errors: errors)
    }
    
    private func recoverFromArchives() async -> PartialRecoveryResult {
        var conversations = 0
        var messages = 0
        var errors: [String] = []
        
        let archiveDir = chatStorage.documentsDirectory.appendingPathComponent("archived_conversations")
        
        guard chatStorage.fileManager.fileExists(atPath: archiveDir.path) else {
            return PartialRecoveryResult(conversations: 0, messages: 0, errors: [])
        }
        
        do {
            let archiveFiles = try chatStorage.fileManager.contentsOfDirectory(at: archiveDir, includingPropertiesForKeys: nil)
            
            for file in archiveFiles where file.pathExtension == "json" {
                let conversationId = file.deletingPathExtension().lastPathComponent
                
                // Only recover if not already in main storage
                if chatStorage.conversationHistory[conversationId] == nil {
                    do {
                        let data = try Data(contentsOf: file)
                        let decoder = JSONDecoder()
                        decoder.dateDecodingStrategy = .iso8601
                        
                        var archivedMessages = try decoder.decode([Message].self, from: data)
                        validator.cleanupMessages(&archivedMessages)
                        
                        if !archivedMessages.isEmpty {
                            chatStorage.conversationHistory[conversationId] = archivedMessages
                            conversations += 1
                            messages += archivedMessages.count
                        }
                    } catch {
                        errors.append("Failed to recover archived conversation \(conversationId): \(error.localizedDescription)")
                    }
                }
            }
        } catch {
            errors.append("Failed to access archive directory: \(error.localizedDescription)")
        }
        
        return PartialRecoveryResult(conversations: conversations, messages: messages, errors: errors)
    }
    
    private func performFinalValidation() async {
        // Validate all recovered conversations
        var validatedHistory: [String: [Message]] = [:]
        
        for (id, messages) in chatStorage.conversationHistory {
            var validatedMessages = messages
            validator.cleanupMessages(&validatedMessages)
            
            if !validatedMessages.isEmpty {
                validatedHistory[id] = validatedMessages
            }
        }
        
        chatStorage.conversationHistory = validatedHistory
        chatStorage.saveAllConversations()
    }
    
    // MARK: - Specific Recovery Methods
    
    private func tryRecoverFromMainStorage(id: String) async -> [Message]? {
        return chatStorage.getConversation(id: id)
    }
    
    private func tryRecoverFromBackup(id: String) async -> [Message]? {
        guard chatStorage.fileManager.fileExists(atPath: chatStorage.backupFile.path) else { return nil }
        
        do {
            let data = try Data(contentsOf: chatStorage.backupFile)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let backupConversations = try decoder.decode([String: [Message]].self, from: data)
            return backupConversations[id]
        } catch {
            return nil
        }
    }
    
    private func tryRecoverFromArchive(id: String) async -> [Message]? {
        let archiveFile = chatStorage.documentsDirectory
            .appendingPathComponent("archived_conversations")
            .appendingPathComponent("\(id).json")
        
        guard chatStorage.fileManager.fileExists(atPath: archiveFile.path) else { return nil }
        
        do {
            let data = try Data(contentsOf: archiveFile)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode([Message].self, from: data)
        } catch {
            return nil
        }
    }
    
    private func tryRecoverFromTempFiles(id: String) async -> [Message]? {
        let tempDir = chatStorage.documentsDirectory.appendingPathComponent("temp")
        
        guard chatStorage.fileManager.fileExists(atPath: tempDir.path) else { return nil }
        
        do {
            let tempFiles = try chatStorage.fileManager.contentsOfDirectory(at: tempDir, includingPropertiesForKeys: nil)
            
            for file in tempFiles where file.lastPathComponent.contains(id) {
                let data = try Data(contentsOf: file)
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                
                if let messages = try? decoder.decode([Message].self, from: data) {
                    return messages
                }
            }
        } catch {
            return nil
        }
        
        return nil
    }
    
    // MARK: - Diagnostic Methods
    
    private func checkStorageIntegrity() async -> [String] {
        var issues: [String] = []
        
        // Check if main file exists and is readable
        if !chatStorage.fileManager.fileExists(atPath: chatStorage.conversationsFile.path) {
            issues.append("Main conversations file is missing")
        } else {
            do {
                _ = try Data(contentsOf: chatStorage.conversationsFile)
            } catch {
                issues.append("Main conversations file is corrupted: \(error.localizedDescription)")
            }
        }
        
        // Check backup file
        if !chatStorage.fileManager.fileExists(atPath: chatStorage.backupFile.path) {
            issues.append("Backup file is missing")
        }
        
        // Check file permissions
        if !chatStorage.fileManager.isWritableFile(atPath: chatStorage.documentsDirectory.path) {
            issues.append("Documents directory is not writable")
        }
        
        return issues
    }
    
    private func checkConversationConsistency() async -> [String] {
        var issues: [String] = []
        
        for (id, messages) in chatStorage.conversationHistory {
            let validation = validator.validateConversationHistory(messages)
            if !validation.isValid {
                issues.append("Conversation \(id) has consistency issues: \(validation.issues.joined(separator: ", "))")
            }
        }
        
        return issues
    }
    
    private func performAutomaticRepairs(for issues: [String]) async -> [String] {
        var repairs: [String] = []
        
        for issue in issues {
            if issue.contains("corrupted") {
                // Try to recover from backup
                if await recoverFromBackup().conversations > 0 {
                    repairs.append("Recovered corrupted data from backup")
                }
            } else if issue.contains("missing") {
                // Try to recreate missing files
                chatStorage.saveAllConversations()
                repairs.append("Recreated missing storage files")
            } else if issue.contains("consistency") {
                // Fix consistency issues
                await performFinalValidation()
                repairs.append("Fixed conversation consistency issues")
            }
        }
        
        return repairs
    }
    
    // MARK: - Helper Methods
    
    private func updateProgress(_ progress: Double, _ message: String) async {
        await MainActor.run {
            self.recoveryProgress = progress
            self.recoveryMessage = message
        }
    }
}

// MARK: - Supporting Types

struct RecoveryResult {
    let success: Bool
    let conversationsRecovered: Int
    let messagesRecovered: Int
    let errors: [String]
    
    var description: String {
        if success {
            return "Recovery successful: \(conversationsRecovered) conversations, \(messagesRecovered) messages recovered"
        } else {
            return "Recovery failed: \(errors.joined(separator: ", "))"
        }
    }
}

struct PartialRecoveryResult {
    let conversations: Int
    let messages: Int
    let errors: [String]
}

struct DiagnosticReport {
    let issues: [String]
    let repairs: [String]
    let timestamp: Date
    
    var hasIssues: Bool {
        return !issues.isEmpty
    }
    
    var description: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        
        var report = "Diagnostic Report (\(formatter.string(from: timestamp)))\n"
        
        if issues.isEmpty {
            report += "✅ No issues found"
        } else {
            report += "⚠️ Issues found:\n"
            for issue in issues {
                report += "  • \(issue)\n"
            }
        }
        
        if !repairs.isEmpty {
            report += "\n🔧 Repairs performed:\n"
            for repair in repairs {
                report += "  • \(repair)\n"
            }
        }
        
        return report
    }
}