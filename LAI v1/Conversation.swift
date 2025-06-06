import Foundation

struct Conversation: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    let dateCreated: TimeInterval
    var lastModified: TimeInterval
    var modelType: AIModelType
    
    init(id: UUID = UUID(), title: String = "", dateCreated: TimeInterval = Date().timeIntervalSince1970, modelType: AIModelType = .gemini) {
        self.id = id
        self.title = title
        self.dateCreated = dateCreated
        self.lastModified = dateCreated
        self.modelType = modelType
    }
    
    static func == (lhs: Conversation, rhs: Conversation) -> Bool {
        return lhs.id == rhs.id && lhs.modelType == rhs.modelType
    }
}
