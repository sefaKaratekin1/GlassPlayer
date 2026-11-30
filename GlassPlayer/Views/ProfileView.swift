import SwiftUI

struct ProfileView: View {
    @ObservedObject var authManager = AuthManager.shared
    @ObservedObject var cloudService = CloudService.shared
    @Environment(\.dismiss) var dismiss
    
    @State private var showingAuthSheet: Bool = false
    @State private var showingSecretAdminPrompt: Bool = false
    @State private var showingServerSettingsSheet: Bool = false
    @State private var adminSecretInput: String = ""
    @State private var adminErrorMessage: String = ""
    
    @State private var inputUsername: String = ""
    @State private var inputDisplayName: String = ""
    @State private var inputBio: String = ""
    
    @State private var selectedTab: Int = 0 // 0: Profilim, 1: Topluluk & Takip
    @State private var versionTapCount: Int = 0
    
    var body: some View {
        ZStack {
            LiquidBackgroundView()
            
            VStack(spacing: 16) {
                // MARK: - Üst Bar (HIG Uyumlu Navigation)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Hesap & Topluluk")
                            .font(.system(.title2, design: .rounded).weight(.bold))
                            .foregroundColor(.white)
                        
                        Text(authManager.currentUser.isGuest ? "Misafir Dinleyici" : "@\(authManager.currentUser.username)")
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    
                    Spacer()
                    
                    // Sunucu Durum Rozeti (Dokunulduğunda Sunucu Ayarı Açılır)
                    Button {
                        triggerHaptic(.light)
                        showingServerSettingsSheet = true
                    } label: {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(cloudService.isOnline ? Color.green : Color.orange)
                                .frame(width: 8, height: 8)
                            Text(cloudService.isOnline ? "Bulut Aktif" : "Yerel Mod")
                                .font(.system(.caption2, design: .rounded).weight(.semibold))
                                .foregroundColor(.white.opacity(0.8))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .liquidGlass(cornerRadius: 12, opacity: 0.4, borderOpacity: 0.25)
                    }
                    .frame(minHeight: 44)
                    
                    // Kapat Butonu (Minimum 44x44pt HIG Dokunma Alanı)
                    Button {
                        triggerHaptic(.light)
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(.subheadline, design: .rounded).weight(.bold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .liquidGlassCircle(borderOpacity: 0.4)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                
                // MARK: - HIG Sekmeler (Sadece Profilim ve Topluluk)
                HStack(spacing: 12) {
                    TabPill(title: "Profilim", isSelected: selectedTab == 0) {
                        triggerHaptic(.light)
                        selectedTab = 0
                    }
                    TabPill(title: "Topluluk & Takip", isSelected: selectedTab == 1) {
                        triggerHaptic(.selection)
                        selectedTab = 1
                    }
                }
                .padding(.horizontal, 20)
                
                ScrollView {
                    VStack(spacing: 18) {
                        if selectedTab == 0 {
                            profileSection
                        } else {
                            communitySection
                        }
                        
                        // MARK: - Gizli Admin Tetikleyici (HIG Uyumlu Sürüm Bilgisi)
                        // Kullanıcı bu yazıya 5 kez dokunduğunda gizli doğrulama açılır
                        VStack(spacing: 4) {
                            Text("GlassPlayer v1.0 • Liquid Glass Audio Engine")
                                .font(.system(.caption2, design: .monospaced))
                                .foregroundColor(.white.opacity(0.3))
                                .onTapGesture {
                                    versionTapCount += 1
                                    triggerHaptic(.light)
                                    if versionTapCount >= 5 {
                                        versionTapCount = 0
                                        triggerHaptic(.medium)
                                        showingSecretAdminPrompt = true
                                    }
                                }
                            
                            if authManager.isAdminSessionActive {
                                Text("• Yönetici Ayrıcalıkları Aktif •")
                                    .font(.system(.caption2, design: .rounded).weight(.bold))
                                    .foregroundColor(.cyan.opacity(0.7))
                            }
                        }
                        .padding(.top, 24)
                        .padding(.bottom, 16)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                }
            }
        }
        .sheet(isPresented: $showingAuthSheet) {
            authModalSheet
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showingServerSettingsSheet) {
            serverSettingsModal
                .presentationDetents([.medium])
        }
        .alert("Sistem Doğrulaması", isPresented: $showingSecretAdminPrompt) {
            SecureField("Güvenlik Anahtarı", text: $adminSecretInput)
            Button("İptal", role: .cancel) {
                adminSecretInput = ""
            }
            Button("Onayla") {
                if authManager.unlockAdminAccess(withSecret: adminSecretInput) {
                    adminSecretInput = ""
                } else {
                    adminErrorMessage = "Geçersiz anahtar."
                }
            }
        } message: {
            Text("Lütfen size sağlanan sistem güvenlik anahtarını girin.")
        }
    }
    
    // MARK: - Profilim Ekranı
    private var profileSection: some View {
        VStack(spacing: 16) {
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: authManager.currentUser.isArtist ? [.cyan, .purple] : [.blue, .indigo],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 80, height: 80)
                    
                    Text(String(authManager.currentUser.displayName.prefix(1)).uppercased())
                        .font(.system(.title, design: .rounded).weight(.bold))
                        .foregroundColor(.white)
                }
                
                VStack(spacing: 4) {
                    HStack(spacing: 6) {
                        Text(authManager.currentUser.displayName)
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .foregroundColor(.white)
                        
                        if authManager.currentUser.isArtist {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundColor(.cyan)
                                .font(.system(.subheadline))
                        }
                    }
                    
                    Text(authManager.currentUser.role.rawValue)
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundColor(.cyan)
                    
                    if !authManager.currentUser.bio.isEmpty {
                        Text(authManager.currentUser.bio)
                            .font(.system(.footnote))
                            .foregroundColor(.white.opacity(0.7))
                            .multilineTextAlignment(.center)
                            .padding(.top, 2)
                    }
                }
                
                HStack(spacing: 36) {
                    VStack(spacing: 2) {
                        Text("\(authManager.currentUser.followingUserIds.count)")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundColor(.white)
                        Text("Takip Edilen")
                            .font(.system(.caption2))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    
                    VStack(spacing: 2) {
                        Text("\(authManager.currentUser.followerCount)")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundColor(.white)
                        Text("Takipçi")
                            .font(.system(.caption2))
                            .foregroundColor(.white.opacity(0.6))
                    }
                }
                .padding(.top, 4)
            }
            .padding(20)
            .liquidGlass(cornerRadius: 24, opacity: 0.6, borderOpacity: 0.35)
            
            // Hesap Durumu
            HStack(spacing: 12) {
                Image(systemName: authManager.canUploadMusic() ? "music.mic" : "headphones")
                    .font(.system(.title2))
                    .foregroundColor(authManager.canUploadMusic() ? .cyan : .white.opacity(0.5))
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(authManager.canUploadMusic() ? "Şarkı Yayınlama Yetkisi Açık" : "Normal Dinleyici Hesabı")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundColor(.white)
                    Text(authManager.canUploadMusic() ? "Kendi müziklerinizi yayınlayabilir ve paylaşabilirsiniz." : "Yönetici onayı ile Şarkıcı/Sanatçı rütbesine geçebilirsiniz.")
                        .font(.system(.caption))
                        .foregroundColor(.white.opacity(0.6))
                }
                Spacer()
            }
            .padding(16)
            .liquidGlass(cornerRadius: 18, opacity: 0.45, borderOpacity: 0.25)
            
            // Giriş / Kayıt Butonu
            if authManager.currentUser.isGuest {
                Button {
                    triggerHaptic(.medium)
                    showingAuthSheet = true
                } label: {
                    Text("Kendi Hesabını Oluştur / Giriş Yap")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            } else {
                Button {
                    triggerHaptic(.medium)
                    authManager.logout()
                } label: {
                    Text("Misafir Moduna Geç (Oturumu Kapat)")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundColor(.red.opacity(0.85))
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .liquidGlass(cornerRadius: 16, opacity: 0.4, borderOpacity: 0.2)
                }
            }
        }
    }
    
    // MARK: - Topluluk ve Takip Ekranı
    private var communitySection: some View {
        VStack(spacing: 12) {
            let others = authManager.allUsers.filter { $0.id != authManager.currentUser.id }
            
            if others.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "person.2.slash")
                        .font(.system(size: 40))
                        .foregroundColor(.white.opacity(0.3))
                    Text("Henüz başka kayıtlı kullanıcı yok")
                        .font(.system(.subheadline, design: .rounded).weight(.medium))
                        .foregroundColor(.white.opacity(0.6))
                    Text("Arkadaşlarınızla aynı sunucuya bağlanarak buradan takipleşebilir ve sohbet edebilirsiniz.")
                        .font(.system(.caption))
                        .foregroundColor(.white.opacity(0.4))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                .padding(.vertical, 32)
            } else {
                ForEach(others, id: \.id) { user in
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(user.isArtist ? LinearGradient(colors: [.cyan, .purple], startPoint: .topLeading, endPoint: .bottomTrailing) : LinearGradient(colors: [.gray.opacity(0.4), .blue.opacity(0.4)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 44, height: 44)
                            
                            Text(String(user.displayName.prefix(1)).uppercased())
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundColor(.white)
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(user.displayName)
                                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                    .foregroundColor(.white)
                                
                                if user.isArtist {
                                    Image(systemName: "checkmark.seal.fill")
                                        .font(.system(.caption))
                                        .foregroundColor(.cyan)
                                }
                            }
                            
                            Text("\(user.role.rawValue) • \(user.followerCount) Takipçi")
                                .font(.system(.caption2))
                                .foregroundColor(.white.opacity(0.6))
                        }
                        
                        Spacer()
                        
                        // Eğer yönetici oturumu aktifse Sanatçı yapma butonu göster
                        if authManager.isAdminSessionActive {
                            Button {
                                triggerHaptic(.medium)
                                if user.role == .artist {
                                    authManager.demoteFromArtist(userId: user.id)
                                } else {
                                    authManager.promoteToArtist(userId: user.id)
                                }
                            } label: {
                                Text(user.role == .artist ? "İptal" : "Sanatçı Yap")
                                    .font(.system(.caption2, design: .rounded).weight(.bold))
                                    .foregroundColor(user.role == .artist ? .red.opacity(0.8) : .white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(user.role == .artist ? Color.red.opacity(0.2) : Color.purple.opacity(0.6)))
                            }
                        }
                        
                        // Takip Et / Takipten Çık
                        let isFollowing = authManager.isFollowing(userId: user.id)
                        Button {
                            triggerHaptic(.selection)
                            authManager.toggleFollow(targetUserId: user.id)
                        } label: {
                            Text(isFollowing ? "Takipte" : "Takip Et")
                                .font(.system(.caption, design: .rounded).weight(.bold))
                                .foregroundColor(isFollowing ? .white.opacity(0.7) : .white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(isFollowing ? Color.white.opacity(0.15) : Color.cyan.opacity(0.8)))
                        }
                        .frame(minHeight: 44)
                    }
                    .padding(12)
                    .liquidGlass(cornerRadius: 16, opacity: 0.45, borderOpacity: 0.2)
                }
            }
        }
    }
    
    // MARK: - Kayıt / Giriş Modalı
    private var authModalSheet: some View {
        ZStack {
            LiquidBackgroundView()
            
            VStack(spacing: 20) {
                Text("Hesap Oluştur / Giriş Yap")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundColor(.white)
                    .padding(.top, 24)
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Kullanıcı Adı")
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundColor(.white.opacity(0.8))
                    
                    TextField("kullanici_adi", text: $inputUsername)
                        .foregroundColor(.white)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.3)))
                    
                    Text("Görünen Adınız")
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundColor(.white.opacity(0.8))
                    
                    TextField("Ad Soyad", text: $inputDisplayName)
                        .foregroundColor(.white)
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.3)))
                    
                    Text("Biyografi (İsteğe Bağlı)")
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundColor(.white.opacity(0.8))
                    
                    TextField("Müzik tutkunu...", text: $inputBio)
                        .foregroundColor(.white)
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.3)))
                }
                .padding(20)
                .liquidGlass(cornerRadius: 24, opacity: 0.6, borderOpacity: 0.3)
                .padding(.horizontal, 20)
                
                Button {
                    triggerHaptic(.medium)
                    let dName = inputDisplayName.isEmpty ? inputUsername : inputDisplayName
                    authManager.register(username: inputUsername, displayName: dName, bio: inputBio)
                    showingAuthSheet = false
                } label: {
                    Text("Giriş Yap")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                }
                .disabled(inputUsername.trimmingCharacters(in: .whitespaces).isEmpty)
                .padding(.horizontal, 20)
                
                Spacer()
            }
        }
    }
    
    // MARK: - Sunucu Ayarları Modalı
    private var serverSettingsModal: some View {
        ZStack {
            LiquidBackgroundView()
            
            VStack(spacing: 16) {
                Text("Bulut Sunucu Ayarları")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundColor(.white)
                    .padding(.top, 24)
                
                Text("Ücretsiz barındırdığınız Render, Vercel veya Glitch backend adresinizi buradan belirleyebilirsiniz.")
                    .font(.system(.footnote))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
                
                TextField("https://...", text: $cloudService.serverBaseUrl)
                    .foregroundColor(.white)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.35)))
                    .padding(.horizontal, 20)
                
                Button {
                    triggerHaptic(.medium)
                    cloudService.checkServerHealth()
                    showingServerSettingsSheet = false
                } label: {
                    Text("Kaydet ve Test Et")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal, 20)
                
                Spacer()
            }
        }
    }
    
    private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
}
struct TabPill: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? Color.accentColor.opacity(0.2) : Color.clear)
                .clipShape(Capsule())
        }
    }
}