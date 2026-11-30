import SwiftUI

struct AddTrackView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var downloadManager = YouTubeDownloadManager.shared
    @StateObject private var spotifyManager = SpotifyDownloadManager.shared
    @ObservedObject var authManager = AuthManager.shared
    
    @State private var selectedSourceTab: Int = 0 // 0: YouTube Tekli, 1: Spotify Çalma Listesi
    @State private var youtubeURL: String = ""
    @State private var spotifyURL: String = ""
    @State private var customServerURL: String = ""
    @State private var showCustomServerField: Bool = false
    @State private var showSuccessAlert: Bool = false
    
    var body: some View {
        ZStack {
            LiquidBackgroundView()
            
            VStack(spacing: 16) {
                // Üst Bar
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Şarkı & Liste İndir")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        
                        Text("YouTube veya Spotify Çalma Listesi")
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
                .padding(.top, 20)
                
                // Kaynak Seçici Sekmeler (YouTube vs Spotify)
                HStack(spacing: 10) {
                    Button {
                        selectedSourceTab = 0
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.rectangle.fill")
                                .foregroundColor(.red)
                            Text("YouTube MP3")
                                .font(.system(size: 13, weight: selectedSourceTab == 0 ? .bold : .medium))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(selectedSourceTab == 0 ? Color.cyan.opacity(0.4) : Color.white.opacity(0.06))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(selectedSourceTab == 0 ? Color.cyan.opacity(0.8) : Color.white.opacity(0.1), lineWidth: 1)
                        )
                    }
                    
                    Button {
                        selectedSourceTab = 1
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "music.note.list")
                                .foregroundColor(.green)
                            Text("Spotify Çalma Listesi")
                                .font(.system(size: 13, weight: selectedSourceTab == 1 ? .bold : .medium))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(selectedSourceTab == 1 ? Color.cyan.opacity(0.4) : Color.white.opacity(0.06))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(selectedSourceTab == 1 ? Color.cyan.opacity(0.8) : Color.white.opacity(0.1), lineWidth: 1)
                        )
                    }
                }
                .padding(.horizontal, 20)
                
                ScrollView {
                    VStack(spacing: 18) {
                        if selectedSourceTab == 0 {
                            youtubeDownloadSection
                        } else {
                            spotifyDownloadSection
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                }
            }
        }
        .alert("Başarıyla İndirildi!", isPresented: $showSuccessAlert) {
            Button("Harika") {
                dismiss()
            }
        } message: {
            Text("Müzik kütüphanenize eklendi ve internetsiz çalınmaya hazır.")
        }
    }
    
    // MARK: - YouTube İndirme
    private var youtubeDownloadSection: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: "link.badge.plus")
                        .font(.system(size: 18))
                        .foregroundColor(.cyan)
                    Text("YouTube Video Linki")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                }
                
                HStack {
                    TextField("https://youtu.be/...", text: $youtubeURL)
                        .foregroundColor(.white)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    
                    if !youtubeURL.isEmpty {
                        Button {
                            youtubeURL = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.white.opacity(0.4))
                        }
                    } else {
                        Button {
                            if let clip = UIPasteboard.general.string {
                                youtubeURL = clip
                            }
                        } label: {
                            Text("Yapıştır")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.cyan)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(Color.cyan.opacity(0.2)))
                        }
                    }
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.3)))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.15), lineWidth: 1))
            }
            .padding(20)
            .liquidGlass(cornerRadius: 24, opacity: 0.55, borderOpacity: 0.35)
            
            // Durum
            if downloadManager.isDownloading || !downloadManager.statusMessage.isEmpty {
                VStack(spacing: 10) {
                    if downloadManager.isDownloading {
                        ProgressView(value: downloadManager.downloadProgress, total: 1.0)
                            .tint(.cyan)
                    }
                    Text(downloadManager.statusMessage)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
                .padding(14)
                .liquidGlass(cornerRadius: 18, opacity: 0.45, borderOpacity: 0.25)
            }
            
            // İndir Butonu
            Button {
                hideKeyboard()
                downloadManager.downloadAudio(from: youtubeURL, customServerUrl: customServerURL) { result in
                    if case .success = result {
                        youtubeURL = ""
                        showSuccessAlert = true
                    }
                }
            } label: {
                HStack(spacing: 10) {
                    if downloadManager.isDownloading {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.system(size: 20))
                    }
                    Text(downloadManager.isDownloading ? "İndiriliyor..." : "MP3 Olarak İndir")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing))
                .clipShape(RoundedRectangle(cornerRadius: 20))
            }
            .disabled(downloadManager.isDownloading || youtubeURL.trimmingCharacters(in: .whitespaces).isEmpty)
            .opacity((downloadManager.isDownloading || youtubeURL.trimmingCharacters(in: .whitespaces).isEmpty) ? 0.6 : 1.0)
        }
    }
    
    // MARK: - Spotify Çalma Listesi İndirme
    private var spotifyDownloadSection: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: "music.note.list")
                        .font(.system(size: 18))
                        .foregroundColor(.green)
                    Text("Spotify Çalma Listesi Linki")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                }
                
                HStack {
                    TextField("https://open.spotify.com/playlist/...", text: $spotifyURL)
                        .foregroundColor(.white)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    
                    if !spotifyURL.isEmpty {
                        Button {
                            spotifyURL = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.white.opacity(0.4))
                        }
                    } else {
                        Button {
                            if let clip = UIPasteboard.general.string {
                                spotifyURL = clip
                            }
                        } label: {
                            Text("Yapıştır")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.green)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(Color.green.opacity(0.2)))
                        }
                    }
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.3)))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.15), lineWidth: 1))
            }
            .padding(20)
            .liquidGlass(cornerRadius: 24, opacity: 0.55, borderOpacity: 0.35)
            
            // Listeyi Tara Butonu
            Button {
                hideKeyboard()
                spotifyManager.parseSpotifyPlaylist(urlString: spotifyURL) { _ in }
            } label: {
                HStack(spacing: 8) {
                    if spotifyManager.isParsing {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "magnifyingglass")
                    }
                    Text(spotifyManager.isParsing ? "Liste Taranıyor..." : "Listeyi Tara ve Şarkıları Bul")
                        .font(.system(size: 15, weight: .bold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .liquidGlass(cornerRadius: 18, opacity: 0.5, borderOpacity: 0.3)
            }
            .disabled(spotifyManager.isParsing || spotifyURL.trimmingCharacters(in: .whitespaces).isEmpty)
            
            // Bulunan Şarkılar ve Toplu İndirme
            if !spotifyManager.discoveredTracks.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(spotifyManager.playlistTitle)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                            Text("\(spotifyManager.discoveredTracks.count) şarkı tespit edildi")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.6))
                        }
                        Spacer()
                    }
                    
                    // Şarkı önizleme listesi
                    ForEach(spotifyManager.discoveredTracks.prefix(5)) { item in
                        HStack {
                            Image(systemName: item.isDownloaded ? "checkmark.circle.fill" : "music.note")
                                .foregroundColor(item.isDownloaded ? .green : .cyan)
                            Text("\(item.artist) - \(item.title)")
                                .font(.system(size: 13))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Spacer()
                        }
                    }
                    if spotifyManager.discoveredTracks.count > 5 {
                        Text("+ \(spotifyManager.discoveredTracks.count - 5) şarkı daha...")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                    }
                    
                    // Durum
                    if !spotifyManager.statusMessage.isEmpty {
                        Text(spotifyManager.statusMessage)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.cyan)
                            .padding(.top, 4)
                    }
                    
                    // Hepsini İndir Butonu
                    Button {
                        spotifyManager.downloadAllDiscoveredTracks()
                    } label: {
                        HStack(spacing: 8) {
                            if spotifyManager.isDownloadingBatch {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "arrow.down.square.fill")
                            }
                            Text(spotifyManager.isDownloadingBatch ? "İndiriliyor..." : "Tüm Çalma Listesini İndir")
                                .font(.system(size: 15, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(LinearGradient(colors: [.green, .cyan], startPoint: .leading, endPoint: .trailing))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                    }
                    .disabled(spotifyManager.isDownloadingBatch)
                }
                .padding(18)
                .liquidGlass(cornerRadius: 22, opacity: 0.6, borderOpacity: 0.3)
            }
        }
    }
    
    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
