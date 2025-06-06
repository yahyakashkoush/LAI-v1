import SwiftUI
import Combine

// A class to manage conversations between ContentView and ChatStorage
@MainActor
class ConversationManager: ObservableObject {
    @Published var currentConversationId: UUID = UUID()
    @Published var messages: [Message] = []
    @Published var conversations: [Conversation] = []
    
    // Store custom conversation names
    @Published var conversationNames: [String: String] = [:] // key: UUID.uuidString, value: name
    
    private var cancellables = Set<AnyCancellable>()
    // Make chatStorage public to allow direct access for saving
    let chatStorage = ChatStorage.shared
    
    // Thread safety
    private let conversationQueue = DispatchQueue(label: "conversation.manager", qos: .userInitiated)
    private var isLoading = false
    
    // File path for conversation names
    private var namesFilePath: URL {
        let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return documentsDirectory.appendingPathComponent("conversation_names.json")
    }
    
    init() {
        // Load saved conversation names
        self.loadConversationNames()
        
        // Load all conversations from storage
        self.loadAllConversations()
        
        // Initialize with first conversation or create a new one
        let conversationIDs = self.chatStorage.getAllConversationUUIDs()
        if let firstId = conversationIDs.first {
            self.currentConversationId = firstId
            self.messages = self.chatStorage.getConversation(id: firstId)
            print("ConversationManager: Initialized with existing conversation \(firstId)")
        } else {
            // If there are no conversations, create a new one with UUID
            self.currentConversationId = UUID()
            // Add welcome message for new conversations
            let welcomeMessage = Message(text: "I'm your AI assistant. How can I help you today?", isUser: false, isReply: false, originalMessageID: nil, modelType: nil, hasImage: false)
            self.messages = [welcomeMessage]
            self.chatStorage.saveConversation(id: self.currentConversationId, messages: self.messages)
            
            // Add the new conversation to the list
            let newConversation = Conversation(id: self.currentConversationId, title: "New Conversation", modelType: .gemini)
            self.conversations.append(newConversation)
            
            // Save the new conversation name
            self.setConversationName(id: self.currentConversationId, name: "New Conversation")
            print("ConversationManager: Created initial conversation \(self.currentConversationId)")
        }
        
        // Setup publisher to save messages when they change
        self.$messages
            .debounce(for: 0.5, scheduler: RunLoop.main)
            .sink { [weak self] updatedMessages in
                guard let self = self else { return }
                self.chatStorage.saveConversation(id: self.currentConversationId, messages: updatedMessages)
                print("ConversationManager: Auto-saved \(updatedMessages.count) messages")
            }
            .store(in: &self.cancellables)
    }
    
    // MARK: - Conversation Management
    
    // Load all conversations from storage with improved error handling and performance
    func loadAllConversations() {
        guard !isLoading else {
            print("ConversationManager: Already loading conversations, skipping...")
            return
        }
        
        isLoading = true
        print("ConversationManager: Loading all conversations...")
        
        Task {
            do {
                let conversationIDs = chatStorage.getAllConversationUUIDs()
                print("ConversationManager: Found \(conversationIDs.count) conversation IDs")
                
                var newConversations: [Conversation] = []
                
                // Process conversations in batches for better performance
                let batchSize = 10
                for batch in conversationIDs.chunked(into: batchSize) {
                    for id in batch {
                        if let conversation = await createConversationFromID(id) {
                            newConversations.append(conversation)
                        }
                    }
                }
                
                // Update UI on main thread
                await MainActor.run {
                    self.conversations = newConversations.sorted { $0.lastModified > $1.lastModified }
                    print("ConversationManager: Loaded \(self.conversations.count) conversations")
                    self.isLoading = false
                }
                
            } catch {
                await MainActor.run {
                    print("ConversationManager: Error loading conversations: \(error)")
                    self.isLoading = false
                }
            }
        }
    }
    
    // Helper method to create conversation from ID
    private func createConversationFromID(_ id: UUID) async -> Conversation? {
        do {
            let messages = await chatStorage.getConversation(id: id)
            let timestamp = messages.first?.timestamp.timeIntervalSince1970 ?? Date().timeIntervalSince1970
            let lastMessageTime = messages.last?.timestamp.timeIntervalSince1970 ?? timestamp
            
            let title = getConversationName(id: id.uuidString)
            var conversation = Conversation(id: id, title: title, dateCreated: timestamp, modelType: .gemini)
            conversation.lastModified = lastMessageTime
            
            print("ConversationManager: Created conversation \(id) with title '\(title)'")
            return conversation
        } catch {
            print("ConversationManager: Error creating conversation \(id): \(error)")
            return nil
        }
    }
    
    // Load a specific conversation by string ID
    func loadConversation(id: String) {
        print("ConversationManager: Loading conversation with string ID: \(id)")
        
        guard let uuid = UUID(uuidString: id) else {
            print("ConversationManager: ERROR - Invalid UUID string: \(id)")
            return
        }
        
        self.loadConversation(id: uuid)
    }
    
    // Load a specific conversation by UUID
    func loadConversation(id: UUID) {
        print("ConversationManager: Loading conversation with UUID: \(id)")
        
        // Prevent loading the same conversation
        if id == self.currentConversationId {
            print("ConversationManager: Already on conversation \(id), skipping load")
            return
        }
        
        // Save current conversation before switching only if it has messages
        if !self.messages.isEmpty {
            print("ConversationManager: Saving current conversation \(self.currentConversationId) before switching")
            self.chatStorage.saveConversation(id: self.currentConversationId, messages: self.messages)
        }
        
        // Set current conversation ID first
        self.currentConversationId = id
        print("ConversationManager: Set current conversation ID to: \(id)")
        
        // Load messages from storage synchronously for immediate response
        let loadedMessages = self.chatStorage.getConversation(id: id)
        print("ConversationManager: Found \(loadedMessages.count) messages for conversation \(id)")
        
        // Update messages immediately for better responsiveness
        self.messages = loadedMessages
        
        // Add welcome message if conversation is empty
        if self.messages.isEmpty {
            let welcomeMessage = Message(
                text: "I'm your AI assistant. How can I help you today?", 
                isUser: false, 
                modelType: .gemini
            )
            self.messages = [welcomeMessage]
            self.chatStorage.saveConversation(id: self.currentConversationId, messages: self.messages)
            print("ConversationManager: Added welcome message to empty conversation")
        }
        
        // Force UI update on main thread
        DispatchQueue.main.async {
            self.objectWillChange.send()
            print("ConversationManager: UI updated successfully")
        }
        
        // Update last modified timestamp for the conversation
        if let index = self.conversations.firstIndex(where: { $0.id == id }) {
            var updatedConversation = self.conversations[index]
            updatedConversation.lastModified = Date().timeIntervalSince1970
            self.conversations[index] = updatedConversation
            
            // Reorder conversations so the current one is at the top
            self.conversations.sort { $0.lastModified > $1.lastModified }
            print("ConversationManager: Updated conversation timestamp and reordered list")
        }
    }
    
    // Get the model type for a conversation
    func getConversationModelType(id: UUID) -> AIModelType {
        if let conversation = conversations.first(where: { $0.id == id }) {
            return conversation.modelType
        }
        return .gemini // Default fallback
    }
    
    // Update the model type for current conversation
    func updateCurrentConversationModelType(_ modelType: AIModelType) {
        if let index = conversations.firstIndex(where: { $0.id == currentConversationId }) {
            var updatedConversation = conversations[index]
            updatedConversation.modelType = modelType
            conversations[index] = updatedConversation
            print("ConversationManager: Updated model type to \(modelType) for conversation \(currentConversationId)")
        }
    }
    
    // Create a new conversation
    func createNewConversation() {
        print("ConversationManager: Creating new conversation...")
        
        // Save current conversation first if it has messages
        if !self.messages.isEmpty {
            print("ConversationManager: Saving current conversation before creating new one")
            self.chatStorage.saveConversation(id: self.currentConversationId, messages: self.messages)
        }
        
        // Create new conversation ID
        let newId = UUID()
        print("ConversationManager: Created new conversation with ID: \(newId)")
        
        // Set new conversation as current
        self.currentConversationId = newId
        
        // Create welcome message
        let welcomeMessage = Message(
            text: "I'm your AI assistant. How can I help you today?", 
            isUser: false, 
            modelType: .gemini
        )
        
        // Update messages and conversations list on main thread for consistency
        DispatchQueue.main.async {
            self.messages = [welcomeMessage]
            print("ConversationManager: New conversation created with welcome message")
            
            // Add to conversations list with proper timestamp
            let timestamp = Date().timeIntervalSince1970
            var newConversation = Conversation(id: newId, title: "New Conversation", dateCreated: timestamp, modelType: .gemini)
            newConversation.lastModified = timestamp
            self.conversations.insert(newConversation, at: 0) // Add at beginning
            
            // Set initial conversation name
            self.setConversationName(id: newId, name: "New Conversation")
            
            // Force UI update
            self.objectWillChange.send()
            print("ConversationManager: New conversation added to list and UI updated")
        }
        
        // Save new conversation to storage
        self.chatStorage.saveConversation(id: newId, messages: [welcomeMessage])
        
        print("ConversationManager: New conversation saved to storage")
    }
    
    // Delete conversation by string ID
    func deleteConversation(id: String) {
        print("ConversationManager: Deleting conversation with string ID: \(id)")
        
        guard let uuid = UUID(uuidString: id) else {
            print("ConversationManager: ERROR - Invalid UUID string for deletion: \(id)")
            return
        }
        
        self.deleteConversation(id: uuid)
    }
    
    // Delete conversation by UUID
    func deleteConversation(id: UUID) {
        print("ConversationManager: Deleting conversation with UUID: \(id)")
        
        // Remove from storage
        self.chatStorage.deleteConversation(id: id)
        print("ConversationManager: Deleted conversation from storage")
        
        // Remove from conversation names
        self.conversationNames.removeValue(forKey: id.uuidString)
        self.saveConversationNames()
        
        // Process deletion on main thread to ensure UI consistency
        DispatchQueue.main.async {
            // Remove from conversations list
            let originalCount = self.conversations.count
            self.conversations.removeAll { $0.id == id }
            print("ConversationManager: Removed conversation from list (\(originalCount) -> \(self.conversations.count))")
            
            // If we deleted the current conversation, switch to another one
            if self.currentConversationId == id {
                print("ConversationManager: Deleted current conversation, switching to another")
                
                if let firstConversation = self.conversations.first {
                    print("ConversationManager: Switching to first available conversation: \(firstConversation.id)")
                    self.currentConversationId = firstConversation.id
                    let loadedMessages = self.chatStorage.getConversation(id: firstConversation.id)
                    self.messages = loadedMessages.isEmpty ? [Message(text: "I'm your AI assistant. How can I help you today?", isUser: false, modelType: .gemini)] : loadedMessages
                } else {
                    // If no conversations left, create a new one
                    print("ConversationManager: No conversations left, creating new one")
                    let newId = UUID()
                    self.currentConversationId = newId
                    let welcomeMessage = Message(text: "I'm your AI assistant. How can I help you today?", isUser: false, modelType: .gemini)
                    self.messages = [welcomeMessage]
                    self.chatStorage.saveConversation(id: newId, messages: self.messages)
                    
                    // Add new conversation to list
                    let timestamp = Date().timeIntervalSince1970
                    var newConversation = Conversation(id: newId, title: "New Conversation", dateCreated: timestamp, modelType: .gemini)
                    newConversation.lastModified = timestamp
                    self.conversations.insert(newConversation, at: 0)
                    self.setConversationName(id: newId, name: "New Conversation")
                }
            }
            
            // Force UI update
            self.objectWillChange.send()
            print("ConversationManager: UI updated after deletion")
        }
    }
    
    // Update message text
    func updateMessage(id: UUID, newText: String) {
        print("ConversationManager: Updating message \(id) with new text")
        
        // Find and update the message in the current conversation
        if let index = self.messages.firstIndex(where: { $0.id == id }) {
            var updatedMessage = self.messages[index]
            updatedMessage.text = newText
            updatedMessage.isEditing = false
            self.messages[index] = updatedMessage
            
            // Save changes to storage
            self.chatStorage.saveConversation(id: self.currentConversationId, messages: self.messages)
            print("ConversationManager: Message updated and saved: \(id)")
        } else {
            print("ConversationManager: ERROR - Message \(id) not found for update")
        }
    }
    
    // Message management methods
    func saveCurrentConversation() {
        print("ConversationManager: Saving current conversation \(self.currentConversationId)")
        
        // Save the current conversation with all its messages
        self.chatStorage.saveConversation(id: self.currentConversationId, messages: self.messages)
        
        // Update the conversations list
        if let index = self.conversations.firstIndex(where: { $0.id == self.currentConversationId }) {
            var updatedConversation = self.conversations[index]
            updatedConversation.lastModified = Date().timeIntervalSince1970
            self.conversations[index] = updatedConversation
            print("ConversationManager: Updated conversation timestamp in list")
        }
    }
    
    func addMessage(_ message: Message) {
        print("ConversationManager: Adding new message to conversation \(self.currentConversationId)")
        print("ConversationManager: Message text: '\(message.text.prefix(50))...'")
        print("ConversationManager: Message isUser: \(message.isUser)")
        print("ConversationManager: Current messages count: \(self.messages.count)")
        
        // Update messages on main thread for UI consistency
        DispatchQueue.main.async {
            self.messages.append(message)
            print("ConversationManager: Message appended, new count: \(self.messages.count)")
            
            // If this is the first user message, set it as the conversation name
            if message.isUser && self.messages.filter({ $0.isUser }).count == 1 {
                let conversationName = message.text.count > 30 ? 
                    String(message.text.prefix(30)) + "..." : message.text
                self.setConversationName(id: self.currentConversationId, name: conversationName)
                print("ConversationManager: Set conversation name to: \(conversationName)")
            }
            
            // Update the conversations list
            if let index = self.conversations.firstIndex(where: { $0.id == self.currentConversationId }) {
                var updatedConversation = self.conversations[index]
                updatedConversation.lastModified = Date().timeIntervalSince1970
                
                // Update title if this is the first user message
                if message.isUser && self.messages.filter({ $0.isUser }).count == 1 {
                    updatedConversation.title = self.getConversationName(id: self.currentConversationId.uuidString)
                }
                
                self.conversations[index] = updatedConversation
                
                // Move conversation to top of list
                self.conversations.sort { $0.lastModified > $1.lastModified }
                
                print("ConversationManager: Message added and conversation updated: \(message.id)")
            } else {
                // If conversation doesn't exist in list, add it
                let timestamp = Date().timeIntervalSince1970
                let title = self.getConversationName(id: self.currentConversationId.uuidString)
                var conversation = Conversation(id: self.currentConversationId, title: title, dateCreated: timestamp, modelType: .gemini)
                conversation.lastModified = timestamp
                self.conversations.insert(conversation, at: 0)
                print("ConversationManager: Added new conversation to list: \(self.currentConversationId)")
            }
            
            // Force UI update
            self.objectWillChange.send()
            print("ConversationManager: UI update triggered")
        }
        
        // Save to storage (can be done off main thread)
        self.chatStorage.saveConversation(id: self.currentConversationId, messages: self.messages)
        print("ConversationManager: Messages saved to storage")
    }
    
    // Get all conversation IDs
    func getAllConversationIDs() -> [String] {
        return self.chatStorage.getAllConversationIDs()
    }
    
    // Get all conversation UUIDs
    func getAllConversationUUIDs() -> [UUID] {
        return self.chatStorage.getAllConversationUUIDs()
    }
    
    // Get a preview of a conversation
    func getConversationPreview(id: String) -> String {
        let conversationMessages = self.chatStorage.getConversation(id: id)
        
        // Look for the first user message for a better preview
        if let firstUserMessage = conversationMessages.first(where: { $0.isUser }) {
            let previewText = firstUserMessage.text.prefix(50)
            return String(previewText) + (firstUserMessage.text.count > 50 ? "..." : "")
        }
        
        // Fallback to first message if no user messages
        if let firstMessage = conversationMessages.first {
            let previewText = firstMessage.text.prefix(50)
            return String(previewText) + (firstMessage.text.count > 50 ? "..." : "")
        }
        
        return "Empty conversation"
    }
    
    // Get a preview of a conversation with UUID
    func getConversationPreview(id: UUID) -> String {
        return self.getConversationPreview(id: id.uuidString)
    }
    
    // Get conversation timestamp
    func getConversationTimestamp(id: String) -> Date? {
        let conversationMessages = self.chatStorage.getConversation(id: id)
        return conversationMessages.first?.timestamp
    }
    
    // Get conversation timestamp with UUID
    func getConversationTimestamp(id: UUID) -> Date? {
        return self.getConversationTimestamp(id: id.uuidString)
    }
    
    // Format conversation timestamp for display
    func formatConversationTimestamp(id: String) -> String {
        guard let timestamp = self.getConversationTimestamp(id: id) else {
            return "Unknown date"
        }
        
        let formatter = DateFormatter()
        let calendar = Calendar.current
        
        // Format based on how recent the timestamp is
        if calendar.isDateInToday(timestamp) {
            formatter.dateFormat = "h:mm a"
            return "Today, " + formatter.string(from: timestamp)
        } else if calendar.isDateInYesterday(timestamp) {
            formatter.dateFormat = "h:mm a"
            return "Yesterday, " + formatter.string(from: timestamp)
        } else if calendar.isDate(timestamp, equalTo: Date(), toGranularity: .weekOfYear) {
            formatter.dateFormat = "EEEE"
            return formatter.string(from: timestamp)
        } else {
            formatter.dateFormat = "MMM d, yyyy"
            return formatter.string(from: timestamp)
        }
    }
    
    // Format conversation timestamp for display with UUID
    func formatConversationTimestamp(id: UUID) -> String {
        return self.formatConversationTimestamp(id: id.uuidString)
    }
    
    // MARK: - Conversation Names Management
    
    // Set a custom name for a conversation
    func setConversationName(id: String, name: String) {
        print("ConversationManager: Setting name '\(name)' for conversation \(id)")
        self.conversationNames[id] = name
        self.saveConversationNames()
        
        // Update the conversation in the list on main thread
        DispatchQueue.main.async {
            if let uuid = UUID(uuidString: id), let index = self.conversations.firstIndex(where: { $0.id == uuid }) {
                var updatedConversation = self.conversations[index]
                updatedConversation.title = name
                self.conversations[index] = updatedConversation
                
                // Force UI update
                self.objectWillChange.send()
            }
        }
    }
    
    // Set a custom name for a conversation with UUID
    func setConversationName(id: UUID, name: String) {
        self.setConversationName(id: id.uuidString, name: name)
    }
    
    // Get the name of a conversation
    func getConversationName(id: String) -> String {
        // Return custom name if available
        if let customName = self.conversationNames[id], !customName.isEmpty && customName != "I'm your AI assistant. How can I help you today?" {
            return customName
        }
        
        // Otherwise, generate a name from the first user message
        let conversationMessages = self.chatStorage.getConversation(id: id)
        if let firstUserMessage = conversationMessages.first(where: { $0.isUser }) {
            // Use the first user message as title
            let title = firstUserMessage.text.count > 30 ? 
                String(firstUserMessage.text.prefix(30)) + "..." : 
                firstUserMessage.text
            
            // Save this as the conversation name for future use
            self.conversationNames[id] = title
            self.saveConversationNames()
            
            return title
        }
        
        // Fallback
        return "New Conversation"
    }
    
    // Get the name of a conversation with UUID
    func getConversationName(id: UUID) -> String {
        return self.getConversationName(id: id.uuidString)
    }
    
    // Save conversation names to disk
    func saveConversationNames() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(self.conversationNames)
            try data.write(to: self.namesFilePath)
            print("ConversationManager: Saved conversation names to disk")
        } catch {
            print("ConversationManager: ERROR saving conversation names: \(error.localizedDescription)")
        }
    }
    
    // Load conversation names from disk
    private func loadConversationNames() {
        do {
            if FileManager.default.fileExists(atPath: self.namesFilePath.path) {
                let data = try Data(contentsOf: self.namesFilePath)
                let decoder = JSONDecoder()
                let loadedNames = try decoder.decode([String: String].self, from: data)
                
                // Validate and sanitize loaded names
                var sanitizedNames: [String: String] = [:]
                for (id, name) in loadedNames {
                    if StringSafetyHelper.isStringSafeForProcessing(id) && StringSafetyHelper.isStringSafeForProcessing(name) {
                        sanitizedNames[id] = name
                    } else {
                        let sanitizedId = StringSafetyHelper.validateAndSanitizeText(id)
                        let sanitizedName = StringSafetyHelper.validateAndSanitizeText(name)
                        
                        if !sanitizedId.isEmpty && !sanitizedName.isEmpty {
                            sanitizedNames[sanitizedId] = sanitizedName
                        }
                    }
                }
                
                self.conversationNames = sanitizedNames
                print("ConversationManager: Loaded \(self.conversationNames.count) conversation names from disk")
                
                // Save sanitized names if changes were made
                if sanitizedNames.count != loadedNames.count {
                    print("ConversationManager: Sanitized conversation names, saving changes")
                    self.saveConversationNames()
                }
            } else {
                print("ConversationManager: No conversation names file found, starting fresh")
            }
        } catch {
            print("ConversationManager: ERROR loading conversation names: \(error.localizedDescription)")
            self.conversationNames = [:] // Reset if there's an error
        }
    }
    
    // Clear all messages from the current conversation
    func clearMessages() {
        print("ConversationManager: Clearing messages for conversation: \(self.currentConversationId)")
        
        // Create new welcome message
        let welcomeMessage = Message(
            text: "I'm your AI assistant. How can I help you today?", 
            isUser: false, 
            modelType: .gemini
        )
        
        // Update messages on main thread
        DispatchQueue.main.async {
            self.messages = [welcomeMessage]
            print("ConversationManager: Messages cleared and welcome message added")
            
            // Force UI update
            self.objectWillChange.send()
        }
        
        // Save the cleared conversation
        self.chatStorage.saveConversation(id: self.currentConversationId, messages: [welcomeMessage])
    }
}

// MARK: - Array Extension for Batching
extension Array {
    func chunked(into size: Int) -> [[Element]] {
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}
