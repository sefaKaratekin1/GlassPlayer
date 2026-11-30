import SwiftUI

struct PlaylistsView: View {
    @ObservedObject var playlistManager = PlaylistManager.shared
    @ObservedObject var audioManager = AudioManager.shared
    @Environment(\.dismiss) var dismiss
    
    @State private var showNewPlaylistSheet: Bool = false
    @State private var newPlaylistName: String = ""
    @State private var newPlaylistDesc: String = ""
    @State private var selectedPlaylistForDetail: Playlist? = nil
    
    var body: some View {
        ZStack {
            LiquidBackgroundView()
            
            VStack(spacing: 16) {
                // Üst Bar
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Çalma Listeleri")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        
                        Text("Arkadaşlarınızla özel listeler oluşturun")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    
                    Spacer()
                    
                    // Yeni Liste Oluştur Butonu
                    Button {
                        showNewPlaylistSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 38, height: 38)
                            .liquidGlassCircle(borderOpacity: 0.5)
                    }
                    
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 36, height: 36)
                            .liquidGlassCircle(borderOpacity: 0.5)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
                
                // Listeler ScrollView
                if playlistManager.playlists.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "music.note.list")
                            .font(.system(size: 48))
                            .foregroundColor(.white.opacity(0.3))
                        Text("Henüz bir çalma listeniz yok")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(playlistManager.playlists) { playlist in
                                let count = playlist.trackURLs.count
                                let isActive = audioManager.activePlaylist?.id == playlist.id
                                
                                HStack(spacing: 14) {
                                    // İkon
                                    ZStack {
                                        LinearGradient(
                                            colors: isActive ? [Color.cyan.opacity(0.8), Color.blue.opacity(0.6)] : [Color.purple.opacity(0.6), Color.indigo.opacity(0.7)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                        Image(systemName: isActive ? "waveform" : "music.note.list")
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundColor(.white)
                                    }
                                    .frame(width: 50, height: 50)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(Color.white.opacity(0.3), lineWidth: 1)
                                    )
                                    
                                    // Detaylar
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(playlist.name)
                                            .font(.system(size: 16, weight: .bold, design: .rounded))
                                            .foregroundColor(.white)
                                            .lineLimit(1)
                                        
                                        Text("\(count) Parça \(playlist.description.isEmpty ? "" : "• " + playlist.description)")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(.white.opacity(0.6))
                                            .lineLimit(1)
                                    }
                                    
                                    Spacer()
                                    
                                    // Listeyi Çal Butonu
                                    Button {
                                        audioManager.playPlaylist(playlist)
                                        dismiss()
                                    } label: {
                                        Image(systemName: "play.fill")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundColor(.white)
                                            .frame(width: 36, height: 36)
                                            .background(Circle().fill(Color.cyan.opacity(0.8)))
                                    }
                                    
                                    // Sil Butonu
                                    Button {
                                        playlistManager.deletePlaylist(id: playlist.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 13))
                                            .foregroundColor(.red.opacity(0.7))
                                            .frame(width: 32, height: 32)
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .liquidGlass(cornerRadius: 20, opacity: isActive ? 0.75 : 0.45, borderOpacity: isActive ? 0.6 : 0.25)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                    }
                }
            }
        }
        .sheet(isPresented: $showNewPlaylistSheet) {
            ZStack {
                LiquidBackgroundView()
                
                VStack(spacing: 20) {
                    Text("Yeni Çalma Listesi")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.top, 24)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Liste Adı")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white.opacity(0.8))
                        
                        TextField("Örn: Arabada Dinlenecekler", text: $newPlaylistName)
                            .foregroundColor(.white)
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.3)))
                        
                        Text("Açıklama (İsteğe Bağlı)")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white.opacity(0.8))
                        
                        TextField("Arkadaşlarla ortak müzikler...", text: $newPlaylistDesc)
                            .foregroundColor(.white)
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.3)))
                    }
                    .padding(20)
                    .liquidGlass(cornerRadius: 24, opacity: 0.6, borderOpacity: 0.3)
                    .padding(.horizontal, 20)
                    
                    Button {
                        playlistManager.createPlaylist(name: newPlaylistName, description: newPlaylistDesc)
                        newPlaylistName = ""
                        newPlaylistDesc = ""
                        showNewPlaylistSheet = false
                    } label: {
                        Text("Listeyi Oluştur")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .disabled(newPlaylistName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .padding(.horizontal, 20)
                    
                    Spacer()
                }
            }
        }
    }
}
