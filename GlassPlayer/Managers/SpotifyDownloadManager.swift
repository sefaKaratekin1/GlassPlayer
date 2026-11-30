import Foundation
import Combine

struct SpotifyTrackItem: Identifiable, Equatable {
    let id: UUID = UUID()
    let title: String
    let artist: String
    var isDownloaded: Bool = false
    var downloadError: String? = nil
    
    var searchQuery: String {
        return "\(artist) - \(title)"
    }
}

class SpotifyDownloadManager: ObservableObject {
    static let shared = SpotifyDownloadManager()
    
    @Published var isParsing: Bool = false
    @Published var isDownloadingBatch: Bool = false
    @Published var currentTrackIndex: Int = 0
    @Published var totalTracksCount: Int = 0
    @Published var statusMessage: String = ""
    @Published var playlistTitle: String = "Spotify Çalma Listesi"
    @Published var discoveredTracks: [SpotifyTrackItem] = []
    
    // MARK: - Spotify Linkinden Parçaları Çıkarma
    func parseSpotifyPlaylist(urlString: String, completion: @escaping (Result<[SpotifyTrackItem], Error>) -> Void) {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.contains("spotify.com/playlist/") else {
            completion(.failure(NSError(domain: "SpotifyError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Lütfen geçerli bir Spotify Çalma Listesi linki girin."])))
            return
        }
        
        guard let url = URL(string: trimmed) else {
            completion(.failure(NSError(domain: "SpotifyError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Geçersiz URL formatı."])))
            return
        }
        
        let playlistId = extractPlaylistId(from: url)
        guard !playlistId.isEmpty else {
            completion(.failure(NSError(domain: "SpotifyError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Çalma listesi kimliği bulunamadı."])))
            return
        }
        
        DispatchQueue.main.async {
            self.isParsing = true
            self.statusMessage = "Spotify çalma listesi taranıyor..."
            self.discoveredTracks = []
        }
        
        // 1. Önce oEmbed ile liste adını al
        fetchPlaylistMetadata(playlistUrl: trimmed) { [weak self] name in
            guard let self = self else { return }
            DispatchQueue.main.async {
                self.playlistTitle = name ?? "Spotify Çalma Listesi"
            }
            
            // 2. Embed sayfasından şarkıları ayıkla
            self.scrapeEmbedPlaylist(playlistId: playlistId) { result in
                DispatchQueue.main.async {
                    self.isParsing = false
                    switch result {
                    case .success(let tracks):
                        self.discoveredTracks = tracks
                        self.totalTracksCount = tracks.count
                        self.statusMessage = "\(tracks.count) şarkı bulundu!"
                        completion(.success(tracks))
                    case .failure(let error):
                        self.statusMessage = "Liste çekilemedi: \(error.localizedDescription)"
                        completion(.failure(error))
                    }
                }
            }
        }
    }
    
    private func extractPlaylistId(from url: URL) -> String {
        let pathComponents = url.pathComponents
        if let index = pathComponents.firstIndex(of: "playlist"), index + 1 < pathComponents.count {
            let idWithParams = pathComponents[index + 1]
            return idWithParams.components(separatedBy: "?").first ?? idWithParams
        }
        return ""
    }
    
    private func fetchPlaylistMetadata(playlistUrl: String, completion: @escaping (String?) -> Void) {
        guard let encoded = playlistUrl.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let oEmbedURL = URL(string: "https://open.spotify.com/oembed?url=\(encoded)") else {
            completion(nil)
            return
        }
        
        URLSession.shared.dataTask(with: oEmbedURL) { data, _, _ in
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let title = json["title"] as? String else {
                completion(nil)
                return
            }
            completion(title)
        }.resume()
    }
    
    private func scrapeEmbedPlaylist(playlistId: String, completion: @escaping (Result<[SpotifyTrackItem], Error>) -> Void) {
        guard let embedURL = URL(string: "https://open.spotify.com/embed/playlist/\(playlistId)") else {
            completion(.failure(NSError(domain: "URLError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Embed URL oluşturulamadı."])))
            return
        }
        
        var request = URLRequest(url: embedURL)
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
        
        URLSession.shared.dataTask(with: request) { data, _, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data, let html = String(data: data, encoding: .utf8) else {
                completion(.failure(NSError(domain: "DataError", code: 404, userInfo: [NSLocalizedDescriptionKey: "Sayfa verisi okunamadı."])))
                return
            }
            
            // HTML içinden JSON ve parça adlarını ayrıştırma
            var tracks: [SpotifyTrackItem] = []
            
            // Yöntem 1: __NEXT_DATA__ script bloğunu yakala
            if let nextDataRange = html.range(of: "<script id=\"__NEXT_DATA__\" type=\"application/json\">") {
                let subHtml = html[nextDataRange.upperBound...]
                if let endRange = subHtml.range(of: "</script>") {
                    let jsonString = String(subHtml[..<endRange.lowerBound])
                    if let jsonData = jsonString.data(using: .utf8),
                       let jsonObj = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] {
                        tracks = self.parseNextDataTracks(jsonObj)
                    }
                }
            }
            
            // Yöntem 2: Eğer regex/next data ile bulunamadıysa HTML elementlerini regex ile tara
            if tracks.isEmpty {
                tracks = self.parseTracksFromRegex(html: html)
            }
            
            if tracks.isEmpty {
                completion(.failure(NSError(domain: "EmptyError", code: 404, userInfo: [NSLocalizedDescriptionKey: "Çalma listesindeki şarkılar ayrıştırılamadı."])))
            } else {
                completion(.success(tracks))
            }
        }.resume()
    }
    
    private func parseNextDataTracks(_ json: [String: Any]) -> [SpotifyTrackItem] {
        var result: [SpotifyTrackItem] = []
        guard let props = json["props"] as? [String: Any],
              let pageProps = props["pageProps"] as? [String: Any],
              let state = pageProps["state"] as? [String: Any],
              let data = state["data"] as? [String: Any],
              let entity = data["entity"] as? [String: Any],
              let trackList = entity["trackList"] as? [[String: Any]] else {
            return result
        }
        
        for item in trackList {
            let title = (item["title"] as? String) ?? "Bilinmeyen Şarkı"
            let artist = (item["subtitle"] as? String) ?? "Bilinmeyen Sanatçı"
            result.append(SpotifyTrackItem(title: title, artist: artist))
        }
        return result
    }
    
    private func parseTracksFromRegex(html: String) -> [SpotifyTrackItem] {
        var list: [SpotifyTrackItem] = []
        // Basit regex: "name":"...", "artists":[{"name":"..."}]
        let pattern = "\"name\":\"([^\"]+)\",\"artists\":\\[\\{\"name\":\"([^\"]+)\""
        if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
            let nsString = html as NSString
            let matches = regex.matches(in: html, options: [], range: NSRange(location: 0, length: nsString.length))
            for match in matches {
                if match.numberOfRanges >= 3 {
                    let title = nsString.substring(with: match.range(at: 1))
                    let artist = nsString.substring(with: match.range(at: 2))
                    list.append(SpotifyTrackItem(title: title, artist: artist))
                }
            }
        }
        return list
    }
    
    // MARK: - Toplu MP3 İndirme & Otomatik Liste Oluşturma
    func downloadAllDiscoveredTracks() {
        guard !discoveredTracks.isEmpty else { return }
        
        isDownloadingBatch = true
        currentTrackIndex = 0
        totalTracksCount = discoveredTracks.count
        
        // Yeni bir çalma listesi oluştur
        let targetPlaylistName = playlistTitle
        PlaylistManager.shared.createPlaylist(name: targetPlaylistName, description: "Spotify'dan aktarılan çalma listesi")
        
        downloadNextTrackInQueue(targetPlaylistName: targetPlaylistName)
    }
    
    private func downloadNextTrackInQueue(targetPlaylistName: String) {
        guard currentTrackIndex < discoveredTracks.count else {
            DispatchQueue.main.async {
                self.isDownloadingBatch = false
                self.statusMessage = "Tüm Spotify listesi indirildi!"
                // AudioManager kütüphanesini güncelle
                AudioManager.shared.loadTracks(from: AudioManager.shared.activeFolderURL ?? YouTubeDownloadManager.shared.downloadsDirectory)
            }
            return
        }
        
        let track = discoveredTracks[currentTrackIndex]
        let query = track.searchQuery
        
        DispatchQueue.main.async {
            self.statusMessage = "İndiriliyor (\(self.currentTrackIndex + 1)/\(self.totalTracksCount)): \(query)"
        }
        
        // YouTube arama URL'si veya Cobalt audio conversion ile indir
        // YouTube'da şarkı arama bağlantısı: https://www.youtube.com/results?search_query=...
        let searchYoutubeUrl = "https://www.youtube.com/results?search_query=\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"
        
        YouTubeDownloadManager.shared.downloadAudio(from: searchYoutubeUrl) { [weak self] result in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                switch result {
                case .success(let downloadedUrl):
                    self.discoveredTracks[self.currentTrackIndex].isDownloaded = true
                    
                    // İndirilen şarkıyı çalma listesine ekle
                    if let playlist = PlaylistManager.shared.playlists.first(where: { $0.name == targetPlaylistName }) {
                        let audioTrack = AudioTrack(
                            url: downloadedUrl,
                            title: track.title,
                            artist: track.artist,
                            duration: 0,
                            artwork: nil
                        )
                        PlaylistManager.shared.addTrack(audioTrack, to: playlist.id)
                    }
                    
                case .failure(let error):
                    self.discoveredTracks[self.currentTrackIndex].downloadError = error.localizedDescription
                }
                
                self.currentTrackIndex += 1
                // Sıradakini indir
                self.downloadNextTrackInQueue(targetPlaylistName: targetPlaylistName)
            }
        }
    }
}
