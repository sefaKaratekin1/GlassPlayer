import Foundation

struct ChatMessage: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var senderId: UUID
    var senderName: String
    var text: String
    var imageBase64: String? = nil
    var gifUrl: String? = nil
    var timestamp: Date = Date()
    var groupId: UUID? = nil
    var recipientId: UUID? = nil
    
    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: timestamp)
    }
}

struct ChatGroup: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var description: String
    var createdBy: UUID
    var memberIds: [UUID]
    var avatarColorHex: String = "#06b6d4"
    var createdAt: Date = Date()
}
