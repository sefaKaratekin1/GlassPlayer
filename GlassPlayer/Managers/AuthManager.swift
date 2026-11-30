import Foundation
import Combine
import UIKit
import CryptoKit

class AuthManager: ObservableObject {
    static let shared = AuthManager()
    
    @Published var currentUser: UserProfile
    @Published var allUsers: [UserProfile] = []
    @Published var isAuthenticated: Bool = false
    @Published var isAdminSessionActive: Bool = false
    
    private let userDefaultsKey = "GlassPlayer_CurrentUser_v2"
    private let allUsersKey = "GlassPlayer_AllUsers_v2"
    
    // Güvenlik: Admin anahtarı koda açık yazılmaz. SHA-256 hash'i saklanır.
    // Hash: 0fbb93c851da4ec21dc2af433cfe5c4d8fc7bcedd6cf2d2e0f2af9bc90c6aab6
    private let adminHash = "0fbb93c851da4ec21dc2af433cfe5c4d8fc7bcedd6cf2d2e0f2af9bc90c6aab6"
    
    init() {
        let guest = UserProfile(
            username: "misafir",
            displayName: "Misafir Dinleyici",
            role: .listener,
            bio: "İnternetsiz müzik dinliyor",
            isGuest: true
        )
        self.currentUser = guest
        
        loadCurrentUser()
        loadAllUsers()
    }
    
    // MARK: - Misafir Girişi
    func loginAsGuest() {
        let guest = UserProfile(
            username: "misafir",
            displayName: "Misafir Dinleyici",
            role: .listener,
            bio: "İnternetsiz müzik dinliyor",
            isGuest: true
        )
        self.currentUser = guest
        self.isAuthenticated = false
        self.isAdminSessionActive = false
        saveCurrentUser()
    }
    
    // MARK: - Gerçek Kayıt Olma / Giriş
    func register(username: String, displayName: String, bio: String = "") {
        let cleanUsername = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let cleanDisplayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanUsername.isEmpty, !cleanDisplayName.isEmpty else { return }
        
        // Varsa giriş yap
        if let existing = allUsers.first(where: { $0.username == cleanUsername }) {
            self.currentUser = existing
            self.isAuthenticated = true
            saveCurrentUser()
            return
        }
        
        let newUser = UserProfile(
            username: cleanUsername,
            displayName: cleanDisplayName,
            role: .listener,
            bio: bio,
            isVerifiedArtist: false,
            isGuest: false
        )
        
        allUsers.append(newUser)
        self.currentUser = newUser
        self.isAuthenticated = true
        
        saveAllUsers()
        saveCurrentUser()
    }
    
    func logout() {
        loginAsGuest()
    }
    
    // MARK: - Gizli Admin Girişi (SHA-256 Korumalı)
    func unlockAdminAccess(withSecret secret: String) -> Bool {
        let trimmed = secret.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = trimmed.data(using: .utf8) else { return false }
        
        let digest = SHA256.hash(data: data)
        let computedHash = digest.map { String(format: "%02x", $0) }.joined()
        
        if computedHash == adminHash {
            self.isAdminSessionActive = true
            self.currentUser.role = .admin
            self.currentUser.isVerifiedArtist = true
            saveCurrentUser()
            
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            return true
        } else {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.error)
            return false
        }
    }
    
    // MARK: - Admin Yetkisiyle Sanatçı / Şarkıcı Yapma
    func promoteToArtist(userId: UUID) {
        guard isAdminSessionActive || currentUser.role == .admin else { return }
        
        if let index = allUsers.firstIndex(where: { $0.id == userId }) {
            allUsers[index].role = .artist
            allUsers[index].isVerifiedArtist = true
            
            if currentUser.id == userId {
                currentUser = allUsers[index]
            }
            saveAllUsers()
            saveCurrentUser()
        }
    }
    
    func demoteFromArtist(userId: UUID) {
        guard isAdminSessionActive || currentUser.role == .admin else { return }
        
        if let index = allUsers.firstIndex(where: { $0.id == userId }) {
            allUsers[index].role = .listener
            allUsers[index].isVerifiedArtist = false
            
            if currentUser.id == userId {
                currentUser = allUsers[index]
            }
            saveAllUsers()
            saveCurrentUser()
        }
    }
    
    func canUploadMusic() -> Bool {
        return currentUser.isArtist || currentUser.role == .admin || isAdminSessionActive
    }
    
    // MARK: - Takip Etme / Takipten Çıkma
    func toggleFollow(targetUserId: UUID) {
        guard targetUserId != currentUser.id else { return }
        
        if currentUser.followingUserIds.contains(targetUserId) {
            currentUser.followingUserIds.removeAll { $0 == targetUserId }
            if let index = allUsers.firstIndex(where: { $0.id == targetUserId }) {
                allUsers[index].followerCount = max(0, allUsers[index].followerCount - 1)
            }
        } else {
            currentUser.followingUserIds.append(targetUserId)
            if let index = allUsers.firstIndex(where: { $0.id == targetUserId }) {
                allUsers[index].followerCount += 1
            }
        }
        
        if let myIndex = allUsers.firstIndex(where: { $0.id == currentUser.id }) {
            allUsers[myIndex] = currentUser
        }
        
        saveAllUsers()
        saveCurrentUser()
    }
    
    func isFollowing(userId: UUID) -> Bool {
        return currentUser.followingUserIds.contains(userId)
    }
    
    // MARK: - Kalıcı Depolama
    private func saveCurrentUser() {
        if let data = try? JSONEncoder().encode(currentUser) {
            UserDefaults.standard.set(data, forKey: userDefaultsKey)
        }
    }
    
    private func loadCurrentUser() {
        if let data = UserDefaults.standard.data(forKey: userDefaultsKey),
           let user = try? JSONDecoder().decode(UserProfile.self, from: data) {
            self.currentUser = user
            self.isAuthenticated = !user.isGuest
            self.isAdminSessionActive = (user.role == UserRole.admin)
        }
    }
    
    private func saveAllUsers() {
        if let data = try? JSONEncoder().encode(allUsers) {
            UserDefaults.standard.set(data, forKey: allUsersKey)
        }
    }
    
    private func loadAllUsers() {
        if let data = UserDefaults.standard.data(forKey: allUsersKey),
           let users = try? JSONDecoder().decode([UserProfile].self, from: data) {
            self.allUsers = users
        } else {
            self.allUsers = []
            saveAllUsers()
        }
    }
}
