import Foundation
import UIKit

// MARK: - Crash Recovery Service
class CrashRecoveryService {
    static let shared = CrashRecoveryService()
    
    private let fileManager = FileManager.default
    private let documentsDirectory: URL
    private let crashLogFile: URL
    private let recoveryDataFile: URL
    
    private init() {
        documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        crashLogFile = documentsDirectory.appendingPathComponent("crash_recovery.log")
        recoveryDataFile = documentsDirectory.appendingPathComponent("recovery_data.json")
    }
    
    // MARK: - Crash Prevention
    
    /// Validates and sanitizes all app data to prevent string-related crashes
    func performDataSanitization() {
        print("CrashRecoveryService: Starting data sanitization...")
        
        // Sanitize conversation data
        sanitizeConversationData()
        
        // Sanitize conversation names
        sanitizeConversationNames()
        
        // Log completion
        logRecoveryAction("Data sanitization completed successfully")
        print("CrashRecoveryService: Data sanitization completed")
    }
    
    private func sanitizeConversationData() {
        let chatStorage = ChatStorage.shared
        var sanitizedCount = 0
        
        // Get all conversation IDs
        let conversationIds = chatStorage.getAllConversationIDs()
        
        for conversationId in conversationIds {
            // Validate conversation ID
            guard StringSafetyHelper.isStringSafeForProcessing(conversationId) else {
                print("CrashRecoveryService: Removing conversation with invalid ID: \(conversationId)")
                chatStorage.deleteConversation(id: conversationId)
                continue
            }
            
            // Get and validate messages
            let messages = chatStorage.getConversation(id: conversationId)
            var needsUpdate = false
            var sanitizedMessages: [Message] = []
            
            for message in messages {
                if StringSafetyHelper.isStringSafeForProcessing(message.text) {
                    sanitizedMessages.append(message)
                } else {
                    // Sanitize the message text
                    let sanitizedText = StringSafetyHelper.validateAndSanitizeText(message.text)
                    message.updateText(sanitizedText)
                    sanitizedMessages.append(message)
                    needsUpdate = true
                    sanitizedCount += 1
                }
            }
            
            // Save if changes were made
            if needsUpdate {
                chatStorage.saveConversation(id: conversationId, messages: sanitizedMessages)
            }
        }
        
        if sanitizedCount > 0 {
            logRecoveryAction("Sanitized \(sanitizedCount) messages with invalid text")
        }
    }
    
    private func sanitizeConversationNames() {
        // Note: This will be called by ConversationManager during its initialization
        // The actual sanitization is handled in ConversationManager.loadConversationNames()
        print("CrashRecoveryService: Conversation names will be sanitized by ConversationManager")
    }
    
    // MARK: - Recovery Data Management
    
    /// Saves current app state for recovery purposes
    func saveRecoveryData() {
        let recoveryData = RecoveryData(
            timestamp: Date(),
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown",
            conversationCount: ChatStorage.shared.getAllConversationIDs().count,
            lastAction: "App state saved"
        )
        
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(recoveryData)
            try data.write(to: recoveryDataFile)
        } catch {
            print("CrashRecoveryService: Failed to save recovery data: \(error)")
        }
    }
    
    /// Loads recovery data to check for previous crashes
    func loadRecoveryData() -> RecoveryData? {
        guard fileManager.fileExists(atPath: recoveryDataFile.path) else {
            return nil
        }
        
        do {
            let data = try Data(contentsOf: recoveryDataFile)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(RecoveryData.self, from: data)
        } catch {
            print("CrashRecoveryService: Failed to load recovery data: \(error)")
            return nil
        }
    }
    
    // MARK: - Crash Detection and Recovery
    
    /// Checks if the app crashed on the previous launch
    func checkForPreviousCrash() -> Bool {
        guard let recoveryData = loadRecoveryData() else {
            return false
        }
        
        // If the recovery data is recent (within last 5 minutes) and app is starting,
        // it might indicate a crash
        let timeSinceLastSave = Date().timeIntervalSince(recoveryData.timestamp)
        let possibleCrash = timeSinceLastSave < 300 // 5 minutes
        
        if possibleCrash {
            logRecoveryAction("Possible crash detected - last save: \(recoveryData.timestamp)")
            return true
        }
        
        return false
    }
    
    /// Performs recovery actions after a detected crash
    func performCrashRecovery() {
        print("CrashRecoveryService: Performing crash recovery...")
        
        // Log the recovery attempt
        logRecoveryAction("Starting crash recovery process")
        
        // Perform data sanitization
        performDataSanitization()
        
        // Create backup of current data
        createDataBackup()
        
        // Reset any potentially corrupted UI state
        resetUIState()
        
        // Save new recovery data
        saveRecoveryData()
        
        logRecoveryAction("Crash recovery completed")
        print("CrashRecoveryService: Crash recovery completed")
    }
    
    private func createDataBackup() {
        let backupDirectory = documentsDirectory.appendingPathComponent("backups")
        
        do {
            if !fileManager.fileExists(atPath: backupDirectory.path) {
                try fileManager.createDirectory(at: backupDirectory, withIntermediateDirectories: true)
            }
            
            let timestamp = DateFormatter().string(from: Date())
            let backupFile = backupDirectory.appendingPathComponent("conversations_backup_\(timestamp).json")
            
            let conversationsFile = documentsDirectory.appendingPathComponent("conversations.json")
            if fileManager.fileExists(atPath: conversationsFile.path) {
                try fileManager.copyItem(at: conversationsFile, to: backupFile)
                logRecoveryAction("Created data backup: \(backupFile.lastPathComponent)")
            }
        } catch {
            print("CrashRecoveryService: Failed to create backup: \(error)")
        }
    }
    
    private func resetUIState() {
        // Clear any cached UI state that might be corrupted
        UserDefaults.standard.removeObject(forKey: "lastSelectedConversation")
        UserDefaults.standard.removeObject(forKey: "sidebarVisible")
        UserDefaults.standard.synchronize()
        
        logRecoveryAction("Reset UI state")
    }
    
    // MARK: - Logging
    
    private func logRecoveryAction(_ action: String) {
        let timestamp = DateFormatter().string(from: Date())
        let logEntry = "[\(timestamp)] \(action)\n"
        
        if let data = logEntry.data(using: .utf8) {
            if fileManager.fileExists(atPath: crashLogFile.path) {
                if let fileHandle = FileHandle(forWritingAtPath: crashLogFile.path) {
                    fileHandle.seekToEndOfFile()
                    fileHandle.write(data)
                    fileHandle.closeFile()
                }
            } else {
                try? data.write(to: crashLogFile)
            }
        }
    }
    
    /// Gets the crash recovery log
    func getRecoveryLog() -> String {
        guard fileManager.fileExists(atPath: crashLogFile.path) else {
            return "No recovery log found"
        }
        
        do {
            return try String(contentsOf: crashLogFile)
        } catch {
            return "Failed to read recovery log: \(error)"
        }
    }
    
    /// Clears the recovery log
    func clearRecoveryLog() {
        try? fileManager.removeItem(at: crashLogFile)
    }
    
    // MARK: - Emergency Data Recovery
    
    /// Attempts to recover data from backup files
    func emergencyDataRecovery() -> Bool {
        print("CrashRecoveryService: Attempting emergency data recovery...")
        
        let backupDirectory = documentsDirectory.appendingPathComponent("backups")
        
        do {
            let backupFiles = try fileManager.contentsOfDirectory(at: backupDirectory, includingPropertiesForKeys: [.creationDateKey])
            
            // Sort by creation date, newest first
            let sortedBackups = backupFiles.sorted { file1, file2 in
                let date1 = (try? file1.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? Date.distantPast
                let date2 = (try? file2.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? Date.distantPast
                return date1 > date2
            }
            
            // Try to restore from the newest backup
            for backupFile in sortedBackups {
                if restoreFromBackup(backupFile) {
                    logRecoveryAction("Successfully restored from backup: \(backupFile.lastPathComponent)")
                    return true
                }
            }
            
        } catch {
            print("CrashRecoveryService: Failed to access backup directory: \(error)")
        }
        
        logRecoveryAction("Emergency data recovery failed")
        return false
    }
    
    private func restoreFromBackup(_ backupFile: URL) -> Bool {
        do {
            let conversationsFile = documentsDirectory.appendingPathComponent("conversations.json")
            
            // Validate backup file
            let data = try Data(contentsOf: backupFile)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            
            // Try to decode to validate
            _ = try decoder.decode([String: [Message]].self, from: data)
            
            // If validation passes, restore
            try fileManager.copyItem(at: backupFile, to: conversationsFile)
            return true
            
        } catch {
            print("CrashRecoveryService: Failed to restore from backup \(backupFile.lastPathComponent): \(error)")
            return false
        }
    }
}

// MARK: - Recovery Data Model
struct RecoveryData: Codable {
    let timestamp: Date
    let appVersion: String
    let conversationCount: Int
    let lastAction: String
}

// MARK: - ConversationManager Extension for Recovery
extension ConversationManager {
    /// Sanitizes conversation names to prevent string-related crashes
    func sanitizeConversationNames() {
        var sanitizedCount = 0
        var sanitizedNames: [String: String] = [:]
        
        for (id, name) in conversationNames {
            if StringSafetyHelper.isStringSafeForProcessing(id) && StringSafetyHelper.isStringSafeForProcessing(name) {
                sanitizedNames[id] = name
            } else {
                let sanitizedId = StringSafetyHelper.validateAndSanitizeText(id)
                let sanitizedName = StringSafetyHelper.validateAndSanitizeText(name)
                
                if !sanitizedId.isEmpty && !sanitizedName.isEmpty {
                    sanitizedNames[sanitizedId] = sanitizedName
                    sanitizedCount += 1
                }
            }
        }
        
        if sanitizedCount > 0 {
            conversationNames = sanitizedNames
            saveConversationNames()
            print("ConversationManager: Sanitized \(sanitizedCount) conversation names")
        }
    }
}