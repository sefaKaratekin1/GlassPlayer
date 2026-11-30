import SwiftUI

struct TrackListView: View {
    @ObservedObject var audioManager: AudioManager
    @ObservedObject var playlistManager = PlaylistManager.shared
    @Environment(\.dismiss) var dismiss
    @State private var searchText: String = ""
    @State private var trackForPlaylistMenu: AudioTrack? = nil
    
    var filteredTracks: [AudioTrack] {
        if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            return audioManager.tracks
        } else {
            return audioManager.tracks.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.artist.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    var body: some View {
        ZStack {
            LiquidBackgroundView()
            
            VStack(spacing: 16) {
                // Başlık & Kapat Barı
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(audioManager.activePlaylist != nil ? audioManager.activePlaylist!.name : "Tüm Müzikler")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        
                        Text("\(filteredTracks.count) Parça")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    
                    Spacer()
                    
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
                
                // Arama Kutusu
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.white.opacity(0.6))
                    
                    TextField("Şarkı veya sanatçı ara...", text: $searchText)
                        .foregroundColor(.white)
                        .autocorrectionDisabled(true)
                    
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "multiply.circle.fill")
                                .foregroundColor(.white.opacity(0.5))
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .liquidGlass(cornerRadius: 16, opacity: 0.5, borderOpacity: 0.25)
                .padding(.horizontal, 20)
                
                // Parça Listesi
                if filteredTracks.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "music.note.list")
                            .font(.system(size: 48))
                            .foregroundColor(.white.opacity(0.3))
                        Text(searchText.isEmpty ? "Klasörde ses dosyası bulunamadı" : "Aramaya uygun parça bulunamadı")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(filteredTracks) { track in
                                let isCurrent = audioManager.currentTrack?.id == track.id
                                
                                HStack(spacing: 12) {
                                    Button {
                                        audioManager.selectTrack(track)
                                        dismiss()
                                    } label: {
                                        HStack(spacing: 14) {
                                            // Kapak veya İkon
                                            Group {
                                                if let artwork = track.artwork {
                                                    Image(uiImage: artwork)
                                                        .resizable()
                                                        .scaledToFill()
                                                } else {
                                                    ZStack {
                                                        LinearGradient(
                                                            colors: isCurrent ? [Color.cyan.opacity(0.6), Color.blue.opacity(0.8)] : [Color.white.opacity(0.1), Color.white.opacity(0.03)],
                                                            startPoint: .topLeading,
                                                            endPoint: .bottomTrailing
                                                        )
                                                        Image(systemName: isCurrent && audioManager.isPlaying ? "waveform" : "music.note")
                                                            .font(.system(size: 16, weight: .bold))
                                                            .foregroundColor(isCurrent ? .white : .white.opacity(0.7))
                                                    }
                                                }
                                            }
                                            .frame(width: 44, height: 44)
                                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .stroke(isCurrent ? Color.cyan.opacity(0.8) : Color.white.opacity(0.15), lineWidth: 1)
                                            )
                                            
                                            // Şarkı ve Sanatçı
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(track.title)
                                                    .font(.system(size: 15, weight: isCurrent ? .bold : .semibold, design: .rounded))
                                                    .foregroundColor(isCurrent ? .cyan : .white)
                                                    .lineLimit(1)
                                                
                                                Text(track.artist)
                                                    .font(.system(size: 12, weight: .medium))
                                                    .foregroundColor(.white.opacity(0.6))
                                                    .lineLimit(1)
                                            }
                                            
                                            Spacer()
                                            
                                            // Süre
                                            Text(track.formattedDuration)
                                                .font(.system(size: 12, weight: .medium, design: .monospaced))
                                                .foregroundColor(.white.opacity(0.5))
                                        }
                                    }
                                    
                                    // Çalma Listesine Ekle Menüsü
                                    Menu {
                                        ForEach(playlistManager.playlists) { playlist in
                                            Button {
                                                playlistManager.addTrack(track, to: playlist.id)
                                            } label: {
                                                Label(playlist.name, systemImage: "text.badge.plus")
                                            }
                                        }
                                    } label: {
                                        Image(systemName: "plus.circle")
                                            .font(.system(size: 18))
                                            .foregroundColor(.white.opacity(0.6))
                                            .frame(width: 32, height: 32)
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .liquidGlass(cornerRadius: 16, opacity: isCurrent ? 0.75 : 0.45, borderOpacity: isCurrent ? 0.6 : 0.2)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                    }
                }
            }
        }
    }
}
