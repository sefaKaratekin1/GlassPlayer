import Foundation
import Combine

class PlaylistManager: ObservableObject {
    static let shared = PlaylistManager()
    
    @Published var playlists: [Playlist] = []
    @Published var activePlaylist: Playlist? = nil
    
    private let storageKey = "GlassPlayer_Saved_Playlists_v1"
    
    init() {
        loadPlaylists()
    }
    
    func createPlaylist(name: String, description: String = "") {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        let newPlaylist = Playlist(
            name: trimmed,
            description: description,
            createdAt: Date(),
            trackURLs: []
        )
        playlists.append(newPlaylist)
        savePlaylists()
    }
    
    func deletePlaylist(at indexSet: IndexSet) {
        playlists.remove(atOffsets: indexSet)
        savePlaylists()
    }
    
    func deletePlaylist(id: UUID) {
        playlists.removeAll { $0.id == id }
        if activePlaylist?.id == id {
            activePlaylist = nil
        }
        savePlaylists()
    }
    
    func addTrack(_ track: AudioTrack, to playlistId: UUID) {
        guard let index = playlists.firstIndex(where: { $0.id == playlistId }) else { return }
        if !playlists[index].trackURLs.contains(track.url) {
            playlists[index].trackURLs.append(track.url)
            savePlaylists()
        }
    }
    
    func removeTrack(url: URL, from playlistId: UUID) {
        guard let index = playlists.firstIndex(where: { $0.id == playlistId }) else { return }
        playlists[index].trackURLs.removeAll { $0 == url }
        savePlaylists()
    }
    
    func tracks(for playlist: Playlist, allTracks: [AudioTrack]) -> [AudioTrack] {
        return allTracks.filter { playlist.trackURLs.contains($0.url) }
    }
    
    private func savePlaylists() {
        do {
            let data = try JSONEncoder().encode(playlists)
            UserDefaults.standard.set(data, forKey: storageKey)
        } catch {
            print("Çalma listesi kaydedilemedi: \(error.localizedDescription)")
        }
    }
    
    private func loadPlaylists() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else {
            // Varsayılan ilk liste
            self.playlists = [
                Playlist(name: "Favoriler", description: "En sevdiğim şarkılar", createdAt: Date(), trackURLs: [])
            ]
            return
        }
        
        do {
            self.playlists = try JSONDecoder().decode([Playlist].self, data: data)
        } catch {
            print("Çalma listesi yüklenemedi: \(error.localizedDescription)")
        }
    }
}
