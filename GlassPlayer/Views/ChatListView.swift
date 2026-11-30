import SwiftUI

struct ChatListView: View {
    @ObservedObject var chatManager = ChatManager.shared
    @ObservedObject var authManager = AuthManager.shared
    @Environment(\.dismiss) var dismiss
    
    @State private var showingNewGroupSheet: Bool = false
    @State private var newGroupName: String = ""
    @State private var newGroupDesc: String = ""
    @State private var selectedGroup: ChatGroup? = nil
    @State private var selectedUser: UserProfile? = nil
    
    var body: some View {
        NavigationStack {
            ZStack {
                LiquidBackgroundView()
                
                VStack(spacing: 16) {
                    // Üst Bar
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Sohbetler")
                                .font(.system(.title2, design: .rounded).weight(.bold))
                                .foregroundColor(.white)
                            Text("Gruplar ve Özel Mesajlar")
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundColor(.white.opacity(0.6))
                        }
                        
                        Spacer()
                        
                        // Yeni Grup Butonu
                        Button {
                            triggerHaptic(.light)
                            showingNewGroupSheet = true
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "plus")
                                Text("Grup Kur")
                                    .font(.system(.footnote, design: .rounded).weight(.bold))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .liquidGlass(cornerRadius: 14, opacity: 0.5, borderOpacity: 0.3)
                        }
                        .frame(minHeight: 44)
                        
                        // Kapat Butonu
                        Button {
                            triggerHaptic(.light)
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .foregroundColor(.white)
                                .frame(width: 44, height: 44)
                                .liquidGlassCircle(borderOpacity: 0.5)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            // MARK: - Sohbet Grupları
                            Text("Sohbet Grupları")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .foregroundColor(.white.opacity(0.85))
                                .padding(.horizontal, 20)
                            
                            if chatManager.groups.isEmpty {
                                HStack {
                                    Spacer()
                                    VStack(spacing: 8) {
                                        Image(systemName: "person.3")
                                            .font(.system(size: 32))
                                            .foregroundColor(.white.opacity(0.25))
                                        Text("Henüz sohbet grubu kurulmadı")
                                            .font(.system(.caption, design: .rounded))
                                            .foregroundColor(.white.opacity(0.5))
                                        Text("Yukarıdaki 'Grup Kur' butonu ile ilk grubu kurabilirsiniz.")
                                            .font(.system(.caption2))
                                            .foregroundColor(.white.opacity(0.35))
                                    }
                                    .padding(.vertical, 16)
                                    Spacer()
                                }
                                .liquidGlass(cornerRadius: 16, opacity: 0.35, borderOpacity: 0.15)
                                .padding(.horizontal, 20)
                            } else {
                                ForEach(chatManager.groups) { group in
                                    Button {
                                        triggerHaptic(.light)
                                        selectedGroup = group
                                    } label: {
                                        HStack(spacing: 14) {
                                            ZStack {
                                                Circle()
                                                    .fill(
                                                        LinearGradient(colors: [.cyan.opacity(0.8), .indigo.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                                    )
                                                    .frame(width: 46, height: 46)
                                                
                                                Image(systemName: "person.3.fill")
                                                    .font(.system(.subheadline))
                                                    .foregroundColor(.white)
                                            }
                                            
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(group.name)
                                                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                                    .foregroundColor(.white)
                                                
                                                Text(group.description.isEmpty ? "Grup sohbet odası" : group.description)
                                                    .font(.system(.caption))
                                                    .foregroundColor(.white.opacity(0.6))
                                                    .lineLimit(1)
                                            }
                                            
                                            Spacer()
                                            
                                            Image(systemName: "chevron.right")
                                                .font(.system(.caption2).weight(.semibold))
                                                .foregroundColor(.white.opacity(0.4))
                                        }
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 12)
                                        .liquidGlass(cornerRadius: 18, opacity: 0.5, borderOpacity: 0.25)
                                    }
                                    .frame(minHeight: 44)
                                    .padding(.horizontal, 20)
                                }
                            }
                            
                            // MARK: - Topluluk & Arkadaşlar
                            Text("Topluluk (Özel Mesaj)")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .foregroundColor(.white.opacity(0.85))
                                .padding(.horizontal, 20)
                                .padding(.top, 8)
                            
                            let otherUsers = authManager.allUsers.filter { $0.id != authManager.currentUser.id }
                            
                            if otherUsers.isEmpty {
                                HStack {
                                    Spacer()
                                    VStack(spacing: 8) {
                                        Image(systemName: "person.crop.circle.badge.plus")
                                            .font(.system(size: 32))
                                            .foregroundColor(.white.opacity(0.25))
                                        Text("Mesajlaşabileceğiniz kayıtlı kullanıcı yok")
                                            .font(.system(.caption, design: .rounded))
                                            .foregroundColor(.white.opacity(0.5))
                                    }
                                    .padding(.vertical, 16)
                                    Spacer()
                                }
                                .liquidGlass(cornerRadius: 16, opacity: 0.35, borderOpacity: 0.15)
                                .padding(.horizontal, 20)
                            } else {
                                ForEach(otherUsers) { user in
                                    Button {
                                        triggerHaptic(.light)
                                        selectedUser = user
                                    } label: {
                                        HStack(spacing: 14) {
                                            ZStack {
                                                Circle()
                                                    .fill(user.isArtist ? LinearGradient(colors: [.purple, .pink], startPoint: .topLeading, endPoint: .bottomTrailing) : LinearGradient(colors: [.gray.opacity(0.5), .blue.opacity(0.4)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                                    .frame(width: 44, height: 44)
                                                
                                                Text(String(user.displayName.prefix(1)).uppercased())
                                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                                    .foregroundColor(.white)
                                            }
                                            
                                            VStack(alignment: .leading, spacing: 2) {
                                                HStack(spacing: 6) {
                                                    Text(user.displayName)
                                                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                                        .foregroundColor(.white)
                                                    
                                                    if user.isArtist {
                                                        Image(systemName: "checkmark.seal.fill")
                                                            .font(.system(.caption2))
                                                            .foregroundColor(.cyan)
                                                    }
                                                }
                                                
                                                Text("@\(user.username) • \(user.role.rawValue)")
                                                    .font(.system(.caption2))
                                                    .foregroundColor(.white.opacity(0.55))
                                            }
                                            
                                            Spacer()
                                            
                                            Image(systemName: "bubble.left.fill")
                                                .font(.system(.subheadline))
                                                .foregroundColor(.cyan.opacity(0.85))
                                        }
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 10)
                                        .liquidGlass(cornerRadius: 18, opacity: 0.45, borderOpacity: 0.2)
                                    }
                                    .frame(minHeight: 44)
                                    .padding(.horizontal, 20)
                                }
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
            }
            .navigationDestination(isPresented: Binding(
                get: { selectedGroup != nil },
                set: { if !$0 { selectedGroup = nil } }
            )) {
                if let g = selectedGroup {
                    ChatView(group: g, directUser: nil)
                        .navigationBarBackButtonHidden(true)
                }
            }
            .navigationDestination(isPresented: Binding(
                get: { selectedUser != nil },
                set: { if !$0 { selectedUser = nil } }
            )) {
                if let u = selectedUser {
                    ChatView(group: nil, directUser: u)
                        .navigationBarBackButtonHidden(true)
                }
            }
        }
        .sheet(isPresented: $showingNewGroupSheet) {
            ZStack {
                LiquidBackgroundView()
                
                VStack(spacing: 20) {
                    Text("Yeni Sohbet Grubu")
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .foregroundColor(.white)
                        .padding(.top, 24)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Grup Adı")
                            .font(.system(.caption, design: .rounded).weight(.semibold))
                            .foregroundColor(.white.opacity(0.8))
                        
                        TextField("Grup Adı", text: $newGroupName)
                            .foregroundColor(.white)
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.3)))
                        
                        Text("Açıklama (İsteğe Bağlı)")
                            .font(.system(.caption, design: .rounded).weight(.semibold))
                            .foregroundColor(.white.opacity(0.8))
                        
                        TextField("Müzik sohbet odası...", text: $newGroupDesc)
                            .foregroundColor(.white)
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.3)))
                    }
                    .padding(20)
                    .liquidGlass(cornerRadius: 24, opacity: 0.6, borderOpacity: 0.3)
                    .padding(.horizontal, 20)
                    
                    Button {
                        triggerHaptic(.medium)
                        chatManager.createGroup(
                            name: newGroupName,
                            description: newGroupDesc,
                            creatorId: authManager.currentUser.id
                        )
                        newGroupName = ""
                        newGroupDesc = ""
                        showingNewGroupSheet = false
                    } label: {
                        Text("Grubu Oluştur")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing))
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .disabled(newGroupName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .padding(.horizontal, 20)
                    
                    Spacer()
                }
            }
            .presentationDetents([.medium])
        }
    }
    
    private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
}
