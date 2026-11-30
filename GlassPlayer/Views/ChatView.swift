import SwiftUI
import PhotosUI

struct ChatView: View {
    let group: ChatGroup?
    let directUser: UserProfile?
    
    @ObservedObject var chatManager = ChatManager.shared
    @ObservedObject var authManager = AuthManager.shared
    @Environment(\.dismiss) var dismiss
    
    @State private var messageText: String = ""
    @State private var showingGiphyPicker: Bool = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    
    var chatTitle: String {
        if let g = group { return g.name }
        if let u = directUser { return u.displayName }
        return "Sohbet"
    }
    
    var currentMessages: [ChatMessage] {
        if let g = group {
            return chatManager.messagesForGroup(groupId: g.id)
        } else if let u = directUser {
            return chatManager.messagesBetween(userA: authManager.currentUser.id, userB: u.id)
        }
        return []
    }
    
    var body: some View {
        ZStack {
            LiquidBackgroundView()
            
            VStack(spacing: 0) {
                // MARK: - Üst Bar
                HStack(spacing: 12) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 36, height: 36)
                            .liquidGlassCircle(borderOpacity: 0.4)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(chatTitle)
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        
                        Text(group != nil ? "\(group!.description)" : (directUser?.isArtist == true ? "Onaylı Sanatçı" : "Kullanıcı"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.white.opacity(0.6))
                            .lineLimit(1)
                    }
                    
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .liquidGlass(cornerRadius: 0, opacity: 0.4, borderOpacity: 0.2)
                
                // MARK: - Mesaj Listesi
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            if currentMessages.isEmpty {
                                VStack(spacing: 10) {
                                    Image(systemName: "bubble.left.and.bubble.right")
                                        .font(.system(size: 40))
                                        .foregroundColor(.white.opacity(0.3))
                                    Text("Henüz mesaj yok. İlk mesajı siz yazın!")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(.white.opacity(0.5))
                                }
                                .padding(.top, 40)
                            } else {
                                ForEach(currentMessages) { msg in
                                    let isMe = msg.senderId == authManager.currentUser.id
                                    
                                    HStack {
                                        if isMe { Spacer(minLength: 50) }
                                        
                                        VStack(alignment: isMe ? .trailing : .leading, spacing: 4) {
                                            if !isMe && group != nil {
                                                Text(msg.senderName)
                                                    .font(.system(size: 11, weight: .bold))
                                                    .foregroundColor(.cyan)
                                            }
                                            
                                            // Fotoğraf Mesajı
                                            if let base64 = msg.imageBase64,
                                               let data = Data(base64Encoded: base64),
                                               let uiImage = UIImage(data: data) {
                                                Image(uiImage: uiImage)
                                                    .resizable()
                                                    .scaledToFill()
                                                    .frame(maxWidth: 220, maxHeight: 220)
                                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.2), lineWidth: 1))
                                            }
                                            
                                            // GIF Mesajı
                                            if let gifUrl = msg.gifUrl, let url = URL(string: gifUrl) {
                                                AsyncImage(url: url) { phase in
                                                    if let image = phase.image {
                                                        image.resizable()
                                                            .scaledToFit()
                                                            .frame(maxWidth: 200, maxHeight: 180)
                                                            .clipShape(RoundedRectangle(cornerRadius: 14))
                                                    } else {
                                                        ProgressView().frame(width: 150, height: 120)
                                                    }
                                                }
                                            }
                                            
                                            // Metin
                                            if !msg.text.isEmpty {
                                                Text(msg.text)
                                                    .font(.system(size: 14, weight: .medium))
                                                    .foregroundColor(.white)
                                            }
                                            
                                            // Saat
                                            Text(msg.formattedTime)
                                                .font(.system(size: 9, weight: .regular))
                                                .foregroundColor(.white.opacity(0.5))
                                        }
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 10)
                                        .background(
                                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                .fill(isMe ? Color.cyan.opacity(0.4) : Color.white.opacity(0.12))
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                .stroke(isMe ? Color.cyan.opacity(0.6) : Color.white.opacity(0.2), lineWidth: 1)
                                        )
                                        .id(msg.id)
                                        
                                        if !isMe { Spacer(minLength: 50) }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                    }
                    .onChange(of: currentMessages.count) { _ in
                        if let last = currentMessages.last {
                            withAnimation {
                                proxy.scrollTo(last.id, anchor: .bottom)
                            }
                        }
                    }
                }
                
                // MARK: - Mesaj Yazma Barı
                HStack(spacing: 8) {
                    // Fotoğraf Ekleme
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Image(systemName: "photo")
                            .font(.system(size: 18))
                            .foregroundColor(.white.opacity(0.7))
                            .frame(width: 38, height: 38)
                            .liquidGlassCircle(borderOpacity: 0.3)
                    }
                    .onChange(of: selectedPhotoItem) { newItem in
                        Task {
                            if let data = try? await newItem?.loadTransferable(type: Data.self),
                               let uiImage = UIImage(data: data) {
                                chatManager.sendImageMessage(
                                    image: uiImage,
                                    sender: authManager.currentUser,
                                    groupId: group?.id,
                                    recipientId: directUser?.id
                                )
                            }
                        }
                    }
                    
                    // GIPHY GIF Ekleme
                    Button {
                        showingGiphyPicker = true
                    } label: {
                        Text("GIF")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .foregroundColor(.cyan)
                            .frame(width: 38, height: 38)
                            .liquidGlassCircle(borderOpacity: 0.4)
                    }
                    
                    // Metin Kutusu
                    TextField("Mesajınızı yazın...", text: $messageText)
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .liquidGlass(cornerRadius: 18, opacity: 0.5, borderOpacity: 0.25)
                    
                    // Gönder Butonu
                    Button {
                        sendMessage()
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 34))
                            .foregroundColor(messageText.trimmingCharacters(in: .whitespaces).isEmpty ? .gray : .cyan)
                    }
                    .disabled(messageText.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .liquidGlass(cornerRadius: 0, opacity: 0.45, borderOpacity: 0.2)
            }
        }
        .sheet(isPresented: $showingGiphyPicker) {
            GiphyPickerView { gifUrl in
                chatManager.sendGifMessage(
                    gifUrl: gifUrl,
                    sender: authManager.currentUser,
                    groupId: group?.id,
                    recipientId: directUser?.id
                )
            }
        }
    }
    
    private func sendMessage() {
        let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        
        chatManager.sendTextMessage(
            text: text,
            sender: authManager.currentUser,
            groupId: group?.id,
            recipientId: directUser?.id
        )
        messageText = ""
    }
}
