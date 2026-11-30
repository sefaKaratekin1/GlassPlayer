import SwiftUI

struct ContentView: View {
    @StateObject private var audioManager = AudioManager.shared
    @StateObject private var playlistManager = PlaylistManager.shared
    @StateObject private var authManager = AuthManager.shared
    @StateObject private var cloudService = CloudService.shared
    
    @State private var showingFolderPicker: Bool = false
    @State private var showingTrackList: Bool = false
    @State private var showingPlaylists: Bool = false
    @State private var showingAddTrack: Bool = false
    @State private var showingChatList: Bool = false
    @State private var showingProfile: Bool = false
    
    @State private var isDraggingSlider: Bool = false
    @State private var sliderValue: Double = 0
    
    var body: some View {
        ZStack {
            LiquidBackgroundView()
            
            VStack(spacing: 0) {
                // MARK: - Üst Bar (HIG Uyumlu Dokunma Alanları)
                HStack(spacing: 8) {
                    // Yerel Klasör Seç Butonu
                    Button {
                        triggerHaptic(.light)
                        showingFolderPicker = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "folder")
                                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            
                            Text(audioManager.selectedFolderName)
                                .font(.system(.footnote, design: .rounded).weight(.medium))
                                .lineLimit(1)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .liquidGlass(cornerRadius: 14, opacity: 0.5, borderOpacity: 0.25)
                    }
                    .frame(minHeight: 44)
                    
                    Spacer()
                    
                    // Sohbetler Butonu
                    Button {
                        triggerHaptic(.light)
                        showingChatList = true
                    } label: {
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .liquidGlassCircle(borderOpacity: 0.35)
                    }
                    
                    // Şarkı / Spotify İndir Butonu
                    Button {
                        triggerHaptic(.light)
                        showingAddTrack = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.down.circle.fill")
                                .foregroundColor(.cyan)
                            Text("İndir")
                                .font(.system(.footnote, design: .rounded).weight(.bold))
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .liquidGlass(cornerRadius: 14, opacity: 0.5, borderOpacity: 0.3)
                    }
                    .frame(minHeight: 44)
                    
                    // Çalma Listeleri Butonu
                    Button {
                        triggerHaptic(.light)
                        showingPlaylists = true
                    } label: {
                        Image(systemName: "rectangle.stack.fill")
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .liquidGlassCircle(borderOpacity: 0.35)
                    }
                    
                    // Profil Butonu
                    Button {
                        triggerHaptic(.light)
                        showingProfile = true
                    } label: {
                        ZStack {
                            Circle()
                                .fill(authManager.currentUser.isArtist ? LinearGradient(colors: [.cyan, .purple], startPoint: .topLeading, endPoint: .bottomTrailing) : LinearGradient(colors: [.white.opacity(0.2), .white.opacity(0.05)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 40, height: 40)
                            
                            Text(String(authManager.currentUser.displayName.prefix(1)).uppercased())
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .foregroundColor(.white)
                        }
                        .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1))
                    }
                    .frame(width: 44, height: 44)
                    
                    // Şarkı Listesi Butonu
                    Button {
                        triggerHaptic(.light)
                        showingTrackList = true
                    } label: {
                        Image(systemName: "music.note.list")
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .liquidGlassCircle(borderOpacity: 0.35)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                
                Spacer()
                
                // MARK: - Albüm Kapağı / Liquid Glass Gösterge
                ZStack {
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [Color.white.opacity(0.3), Color.cyan.opacity(0.4), Color.clear],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 2
                        )
                        .frame(width: 250, height: 250)
                        .scaleEffect(audioManager.isPlaying ? 1.04 : 1.0)
                        .animation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: audioManager.isPlaying)
                    
                    Group {
                        if let artwork = audioManager.currentTrack?.artwork {
                            Image(uiImage: artwork)
                                .resizable()
                                .scaledToFill()
                        } else {
                            ZStack {
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.12, green: 0.18, blue: 0.28).opacity(0.8),
                                        Color(red: 0.05, green: 0.08, blue: 0.14).opacity(0.8)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                                
                                VStack(spacing: 12) {
                                    Image(systemName: audioManager.isPlaying ? "waveform.circle.fill" : "play.circle.fill")
                                        .font(.system(size: 60, weight: .thin))
                                        .foregroundStyle(
                                            LinearGradient(
                                                colors: [.cyan, .indigo, .white],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .shadow(color: .cyan.opacity(0.5), radius: 12)
                                    
                                    Text(audioManager.activePlaylist?.name ?? (authManager.currentUser.isGuest ? "İnternetsiz Mod" : "Liquid Glass"))
                                        .font(.system(.caption, design: .rounded).weight(.semibold))
                                        .tracking(1.5)
                                        .foregroundColor(.white.opacity(0.5))
                                }
                            }
                        }
                    }
                    .frame(width: 220, height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 32, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.5), Color.clear, Color.cyan.opacity(0.2)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.5
                            )
                    )
                    .shadow(color: Color.black.opacity(0.35), radius: 20, x: 0, y: 12)
                }
                .padding(.vertical, 14)
                
                Spacer()
                
                // MARK: - Şarkı Başlığı & Sanatçı
                VStack(spacing: 4) {
                    Text(audioManager.currentTrack?.title ?? "Müzik Seçilmedi")
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .padding(.horizontal, 30)
                    
                    Text(audioManager.currentTrack?.artist ?? "MP3 klasörünüzü seçin veya link ile indirin")
                        .font(.system(.subheadline, design: .rounded).weight(.medium))
                        .foregroundColor(.white.opacity(0.65))
                        .lineLimit(1)
                }
                .padding(.bottom, 12)
                
                // MARK: - Çalma Modları Seçici Barı (Listeden Çal, Karıştır, Sürekli Tekrarla)
                HStack(spacing: 8) {
                    ForEach(PlaybackMode.allCases, id: \.self) { mode in
                        let isSelected = audioManager.playbackMode == mode
                        
                        Button {
                            triggerHaptic(.selection)
                            audioManager.setPlaybackMode(mode)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: mode.iconName)
                                    .font(.system(.caption2, design: .rounded).weight(isSelected ? .bold : .medium))
                                Text(mode.rawValue)
                                    .font(.system(.caption2, design: .rounded).weight(isSelected ? .bold : .medium))
                            }
                            .foregroundColor(isSelected ? .white : .white.opacity(0.6))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(isSelected ? Color.cyan.opacity(0.4) : Color.white.opacity(0.05))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(isSelected ? Color.cyan.opacity(0.8) : Color.white.opacity(0.1), lineWidth: 1)
                            )
                        }
                        .frame(minHeight: 44)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 14)
                
                // MARK: - İlerleme Çubuğu & Süreler
                VStack(spacing: 6) {
                    Slider(
                        value: Binding(
                            get: {
                                isDraggingSlider ? sliderValue : audioManager.currentTime
                            },
                            set: { newValue in
                                sliderValue = newValue
                            }
                        ),
                        in: 0...max(audioManager.duration, 1),
                        onEditingChanged: { editing in
                            isDraggingSlider = editing
                            if !editing {
                                triggerHaptic(.light)
                                audioManager.seek(to: sliderValue)
                            }
                        }
                    )
                    .tint(.cyan)
                    
                    HStack {
                        Text(formatTime(isDraggingSlider ? sliderValue : audioManager.currentTime))
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundColor(.white.opacity(0.5))
                        
                        Spacer()
                        
                        Text(formatTime(audioManager.duration))
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundColor(.white.opacity(0.5))
                    }
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 16)
                
                // MARK: - Oynatıcı Kontrolleri (Glass Panel & 44pt+ Touch Targets)
                HStack(spacing: 24) {
                    // Oynatma Modunu Döndür
                    Button {
                        triggerHaptic(.selection)
                        audioManager.cyclePlaybackMode()
                    } label: {
                        Image(systemName: audioManager.playbackMode.iconName)
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundColor(.cyan)
                            .frame(width: 44, height: 44)
                            .liquidGlassCircle(borderOpacity: 0.5)
                    }
                    
                    // Önceki Parça
                    Button {
                        triggerHaptic(.medium)
                        audioManager.previousTrack()
                    } label: {
                        Image(systemName: "backward.fill")
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .foregroundColor(.white)
                            .frame(width: 52, height: 52)
                            .liquidGlassCircle(borderOpacity: 0.35)
                    }
                    
                    // Çal / Duraklat (Büyük Cam Buton)
                    Button {
                        triggerHaptic(.medium)
                        audioManager.togglePlayPause()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.cyan.opacity(0.85), Color.blue.opacity(0.65)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 74, height: 74)
                                .shadow(color: Color.cyan.opacity(0.4), radius: 12, x: 0, y: 4)
                            
                            Image(systemName: audioManager.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(.white)
                                .offset(x: audioManager.isPlaying ? 0 : 2)
                        }
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.5), lineWidth: 1.5)
                        )
                    }
                    
                    // Sonraki Parça
                    Button {
                        triggerHaptic(.medium)
                        audioManager.nextTrack()
                    } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .foregroundColor(.white)
                            .frame(width: 52, height: 52)
                            .liquidGlassCircle(borderOpacity: 0.35)
                    }
                    
                    // Çalma Listesine Ekle
                    Menu {
                        ForEach(playlistManager.playlists) { playlist in
                            Button {
                                triggerHaptic(.light)
                                if let track = audioManager.currentTrack {
                                    playlistManager.addTrack(track, to: playlist.id)
                                }
                            } label: {
                                Label(playlist.name, systemImage: "text.badge.plus")
                            }
                        }
                    } label: {
                        Image(systemName: "heart.fill")
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundColor(.pink.opacity(0.85))
                            .frame(width: 44, height: 44)
                            .liquidGlassCircle(borderOpacity: 0.35)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .liquidGlass(cornerRadius: 32, opacity: 0.55, borderOpacity: 0.35)
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
        .sheet(isPresented: $showingFolderPicker) {
            FolderPicker { selectedURL in
                audioManager.setFolder(url: selectedURL)
            }
        }
        .sheet(isPresented: $showingTrackList) {
            TrackListView(audioManager: audioManager)
        }
        .sheet(isPresented: $showingPlaylists) {
            PlaylistsView()
        }
        .sheet(isPresented: $showingAddTrack) {
            AddTrackView()
        }
        .sheet(isPresented: $showingChatList) {
            ChatListView()
        }
        .sheet(isPresented: $showingProfile) {
            ProfileView()
        }
    }
    
    private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
