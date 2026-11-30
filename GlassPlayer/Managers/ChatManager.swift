import Foundation
import Combine
import UIKit

class ChatManager: ObservableObject {
    static let shared = ChatManager()
    
    @Published var groups: [ChatGroup] = []
    @Published var messages: [ChatMessage] = []
    
    private let groupsKey = "GlassPlayer_ChatGroups_v2"
    private let messagesKey = "GlassPlayer_ChatMessages_v2"
    
    init() {
        loadGroups()
        loadMessages()
    }
    
    // MARK: - Grup İşlemleri
    func createGroup(name: String, description: String, creatorId: UUID) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }
        
        let newGroup = ChatGroup(
            name: cleanName,
            description: description,
            createdBy: creatorId,
            memberIds: [creatorId]
        )
        groups.append(newGroup)
        saveGroups()
        
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    
    // MARK: - Mesaj Gönderme
    func sendTextMessage(text: String, sender: UserProfile, groupId: UUID? = nil, recipientId: UUID? = nil) {
        let cleanText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanText.isEmpty else { return }
        
        let message = ChatMessage(
            senderId: sender.id,
            senderName: sender.displayName,
            text: cleanText,
            timestamp: Date(),
            groupId: groupId,
            recipientId: recipientId
        )
        messages.append(message)
        saveMessages()
        
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    
    func sendImageMessage(image: UIImage, caption: String = "", sender: UserProfile, groupId: UUID? = nil, recipientId: UUID? = nil) {
        guard let compressedData = image.jpegData(compressionQuality: 0.5) else { return }
        let base64String = compressedData.base64EncodedString()
        
        let message = ChatMessage(
            senderId: sender.id,
            senderName: sender.displayName,
            text: caption,
            imageBase64: base64String,
            timestamp: Date(),
            groupId: groupId,
            recipientId: recipientId
        )
        messages.append(message)
        saveMessages()
        
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    
    func sendGifMessage(gifUrl: String, sender: UserProfile, groupId: UUID? = nil, recipientId: UUID? = nil) {
        let message = ChatMessage(
            senderId: sender.id,
            senderName: sender.displayName,
            text: "",
            gifUrl: gifUrl,
            timestamp: Date(),
            groupId: groupId,
            recipientId: recipientId
        )
        messages.append(message)
        saveMessages()
        
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    
    // MARK: - Filtreleme
    func messagesForGroup(groupId: UUID) -> [ChatMessage] {
        return messages.filter { $0.groupId == groupId }
    }
    
    func messagesBetween(userA: UUID, userB: UUID) -> [ChatMessage] {
        return messages.filter {
            ($0.senderId == userA && $0.recipientId == userB) ||
            ($0.senderId == userB && $0.recipientId == userA)
        }
    }
    
    // MARK: - Kalıcı Depolama
    private func saveGroups() {
        if let data = try? JSONEncoder().encode(groups) {
            UserDefaults.standard.set(data, forKey: groupsKey)
        }
    }
    
    private func loadGroups() {
        if let data = UserDefaults.standard.data(forKey: groupsKey),
           let loaded = try? JSONDecoder().decode([ChatGroup].self, from: data) {
            self.groups = loaded
        } else {
            // Placeholder kaldırıldı, temiz başlangıç
            self.groups = []
            saveGroups()
        }
    }
    
    private func saveMessages() {
        if let data = try? JSONEncoder().encode(messages) {
            UserDefaults.standard.set(data, forKey: messagesKey)
        }
    }
    
    private func loadMessages() {
        if let data = UserDefaults.standard.data(forKey: messagesKey),
           let loaded = try? JSONDecoder().decode([ChatMessage].self, from: data) {
            self.messages = loaded
        }
    }
}
