import Foundation

enum UserRole: String, Codable, CaseIterable {
    case listener = "Dinleyici"
    case artist = "Sanatçı / Şarkıcı"
    case admin = "Yönetici (Admin)"
    
    var badgeIcon: String {
        switch self {
        case .listener: return "headphones"
        case .artist: return "checkmark.seal.fill"
        case .admin: return "shield.fill"
        }
    }
}

struct UserProfile: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var username: String
    var displayName: String
    var role: UserRole = .listener
    var bio: String = ""
    var avatarBase64: String? = nil
    var followingUserIds: [UUID] = []
    var followerCount: Int = 0
    var isVerifiedArtist: Bool = false
    var isGuest: Bool = false
    
    var isArtist: Bool {
        return role == .artist || role == .admin || isVerifiedArtist
    }
}
