import Foundation

struct Playlist: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var description: String
    var createdAt: Date = Date()
    var trackURLs: [URL]
    
    enum CodingKeys: String, CodingKey {
        case id, name, description, createdAt, trackURLs
    }
}
