import Foundation
import AVFoundation
import MediaPlayer
import UIKit
import Combine

enum PlaybackMode: String, CaseIterable {
    case sequential = "Listeden Çal"
    case shuffle = "Karıştır ve Çal"
    case repeatOne = "Sürekli Tekrarla"
    
    var iconName: String {
        switch self {
        case .sequential: return "list.bullet"
        case .shuffle: return "shuffle"
        case .repeatOne: return "repeat.1"
        }
    }
}

class AudioManager: ObservableObject {
    static let shared = AudioManager()
    
    // MARK: - Published Properties
    @Published var tracks: [AudioTrack] = []
    @Published var currentTrack: AudioTrack?
    @Published var isPlaying: Bool = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var playbackMode: PlaybackMode = .sequential
    @Published var selectedFolderName: String = "Müzikler"
    @Published var isLoadingTracks: Bool = false
    @Published var activePlaylist: Playlist? = nil
    
    // MARK: - Accessible Folder URL
    var activeFolderURL: URL? {
        return securityScopedURL ?? localDownloadsFolderURL
    }
    
    private var localDownloadsFolderURL: URL {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        let musicFolder = paths[0].appendingPathComponent("Downloaded_Music", isDirectory: true)
        if !FileManager.default.fileExists(atPath: musicFolder.path) {
            try? FileManager.default.createDirectory(at: musicFolder, withIntermediateDirectories: true, attributes: nil)
        }
        return musicFolder
    }
    
    // MARK: - Private Properties
    private var player: AVPlayer?
    private var timeObserverToken: Any?
    private var securityScopedURL: URL?
    private var originalIndices: [Int] = []
    private var shuffledIndices: [Int] = []
    private var currentTrackIndex: Int = 0
    private var cancellables = Set<AnyCancellable>()
    
    private let bookmarkKey = "SavedFolderBookmark_v1"
    
    init() {
        configureAudioSession()
        setupRemoteCommandCenter()
        setupNotificationObservers()
        restoreSavedFolderAccess()
    }
    
    deinit {
        removeTimeObserver()
        if let url = securityScopedURL {
            url.stopAccessingSecurityScopedResource()
        }
    }
    
    // MARK: - Audio Session Configuration (Background Audio)
    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, policy: .longFormAudio, options: [])
            try session.setActive(true)
        } catch {
            print("AudioSession hatası: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Notification Observers
    private func setupNotificationObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRouteChange),
            name: AVAudioSession.routeChangeNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleInterruption),
            name: AVAudioSession.interruptionNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(playerItemDidReachEnd),
            name: .AVPlayerItemDidPlayToEndTime,
            object: nil
        )
    }
    
    @objc private func handleRouteChange(notification: Notification) {
        guard let info = notification.userInfo,
              let reasonVal = info[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue: reasonVal) else { return }
        
        if reason == .oldDeviceUnavailable {
            DispatchQueue.main.async { [weak self] in
                self?.pause()
            }
        }
    }
    
    @objc private func handleInterruption(notification: Notification) {
        guard let info = notification.userInfo,
              let typeVal = info[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeVal) else { return }
        
        if type == .began {
            DispatchQueue.main.async { [weak self] in
                self?.pause()
            }
        } else if type == .ended {
            if let optVal = info[AVAudioSessionInterruptionOptionKey] as? UInt {
                let options = AVAudioSession.InterruptionOptions(rawValue: optVal)
                if options.contains(.shouldResume) {
                    DispatchQueue.main.async { [weak self] in
                        self?.play()
                    }
                }
            }
        }
    }
    
    @objc private func playerItemDidReachEnd() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            switch self.playbackMode {
            case .repeatOne:
                self.seek(to: 0)
                self.play()
            case .sequential, .shuffle:
                self.nextTrack()
            }
        }
    }
    
    // MARK: - Lock Screen & Control Center
    private func setupRemoteCommandCenter() {
        let commandCenter = MPRemoteCommandCenter.shared()
        
        commandCenter.playCommand.isEnabled = true
        commandCenter.playCommand.addTarget { [weak self] _ in
            self?.play()
            return .success
        }
        
        commandCenter.pauseCommand.isEnabled = true
        commandCenter.pauseCommand.addTarget { [weak self] _ in
            self?.pause()
            return .success
        }
        
        commandCenter.togglePlayPauseCommand.isEnabled = true
        commandCenter.togglePlayPauseCommand.addTarget { [weak self] _ in
            self?.togglePlayPause()
            return .success
        }
        
        commandCenter.nextTrackCommand.isEnabled = true
        commandCenter.nextTrackCommand.addTarget { [weak self] _ in
            self?.nextTrack()
            return .success
        }
        
        commandCenter.previousTrackCommand.isEnabled = true
        commandCenter.previousTrackCommand.addTarget { [weak self] _ in
            self?.previousTrack()
            return .success
        }
        
        commandCenter.changePlaybackPositionCommand.isEnabled = true
        commandCenter.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let self = self, let positionEvent = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            self.seek(to: positionEvent.positionTime)
            return .success
        }
    }
    
    private func updateNowPlayingInfo() {
        guard let track = currentTrack else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }
        
        var nowPlayingInfo = [String: Any]()
        nowPlayingInfo[MPMediaItemPropertyTitle] = track.title
        nowPlayingInfo[MPMediaItemPropertyArtist] = track.artist
        nowPlayingInfo[MPMediaItemPropertyPlaybackDuration] = duration
        nowPlayingInfo[MPNowPlayingInfoPropertyElapsedPlaybackTime] = currentTime
        nowPlayingInfo[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        
        if let artworkImage = track.artwork {
            let artwork = MPMediaItemArtwork(boundsSize: artworkImage.size) { _ in artworkImage }
            nowPlayingInfo[MPMediaItemPropertyArtwork] = artwork
        }
        
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nowPlayingInfo
    }
    
    // MARK: - Folder Management
    func setFolder(url: URL) {
        if let oldURL = securityScopedURL {
            oldURL.stopAccessingSecurityScopedResource()
        }
        
        guard url.startAccessingSecurityScopedResource() else {
            print("Klasöre güvenlik erişimi sağlanamadı: \(url.path)")
            return
        }
        
        self.securityScopedURL = url
        self.selectedFolderName = url.lastPathComponent
        
        do {
            let bookmark = try url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
            UserDefaults.standard.set(bookmark, forKey: bookmarkKey)
        } catch {
            print("Bookmark hatası: \(error.localizedDescription)")
        }
        
        loadTracks(from: url)
    }
    
    private func restoreSavedFolderAccess() {
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else {
            loadFromDocumentsDirectory()
            return
        }
        
        var isStale = false
        do {
            let resolvedURL = try URL(resolvingBookmarkData: data, options: .withoutUI, relativeTo: nil, bookmarkDataIsStale: &isStale)
            if resolvedURL.startAccessingSecurityScopedResource() {
                self.securityScopedURL = resolvedURL
                self.selectedFolderName = resolvedURL.lastPathComponent
                loadTracks(from: resolvedURL)
            }
        } catch {
            loadFromDocumentsDirectory()
        }
    }
    
    private func loadFromDocumentsDirectory() {
        if let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            self.selectedFolderName = "Yerel Müzikler"
            loadTracks(from: documentsURL)
        }
    }
    
    // MARK: - Scan Audio Files
    func loadTracks(from folderURL: URL) {
        isLoadingTracks = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            let supportedExtensions = ["mp3", "m4a", "wav", "flac", "aac", "alac", "aif", "aiff"]
            let fileManager = FileManager.default
            
            var audioFiles: [URL] = []
            
            // 1. Seçili ana klasörü tara
            if let enumerator = fileManager.enumerator(at: folderURL, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles, .skipsPackageDescendants]) {
                for case let fileURL as URL in enumerator {
                    if supportedExtensions.contains(fileURL.pathExtension.lowercased()) {
                        audioFiles.append(fileURL)
                    }
                }
            }
            
            // 2. İndirilenler klasörünü de tara
            if folderURL != self.localDownloadsFolderURL, FileManager.default.fileExists(atPath: self.localDownloadsFolderURL.path) {
                if let dlEnumerator = fileManager.enumerator(at: self.localDownloadsFolderURL, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles, .skipsPackageDescendants]) {
                    for case let fileURL as URL in dlEnumerator {
                        if supportedExtensions.contains(fileURL.pathExtension.lowercased()) && !audioFiles.contains(fileURL) {
                            audioFiles.append(fileURL)
                        }
                    }
                }
            }
            
            audioFiles.sort { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
            
            var loadedTracks: [AudioTrack] = []
            for fileURL in audioFiles {
                let track = self.extractMetadata(for: fileURL)
                loadedTracks.append(track)
            }
            
            DispatchQueue.main.async {
                self.tracks = loadedTracks
                self.originalIndices = Array(0..<loadedTracks.count)
                self.shuffledIndices = self.originalIndices.shuffled()
                self.isLoadingTracks = false
                
                if self.currentTrack == nil, let first = loadedTracks.first {
                    self.prepareTrack(first, autoPlay: false)
                }
            }
        }
    }
    
    private func extractMetadata(for url: URL) -> AudioTrack {
        let asset = AVURLAsset(url: url)
        var title = url.deletingPathExtension().lastPathComponent
        var artist = "Bilinmeyen Sanatçı"
        var artwork: UIImage? = nil
        let duration = CMTimeGetSeconds(asset.duration)
        let validDuration = duration.isNormal ? duration : 0
        
        let metadata = asset.commonMetadata
        for item in metadata {
            guard let commonKey = item.commonKey else { continue }
            
            if commonKey == .commonKeyTitle, let stringVal = item.stringValue, !stringVal.trimmingCharacters(in: .whitespaces).isEmpty {
                title = stringVal
            } else if commonKey == .commonKeyArtist, let stringVal = item.stringValue, !stringVal.trimmingCharacters(in: .whitespaces).isEmpty {
                artist = stringVal
            } else if commonKey == .commonKeyArtwork, let data = item.dataValue {
                artwork = UIImage(data: data)
            }
        }
        
        return AudioTrack(url: url, title: title, artist: artist, duration: validDuration, artwork: artwork)
    }
    
    // MARK: - Playback Controls
    func selectTrack(_ track: AudioTrack) {
        prepareTrack(track, autoPlay: true)
    }
    
    func playPlaylist(_ playlist: Playlist) {
        self.activePlaylist = playlist
        let playlistTracks = PlaylistManager.shared.tracks(for: playlist, allTracks: tracks)
        if let first = playlistTracks.first {
            prepareTrack(first, autoPlay: true)
        }
    }
    
    private func currentActiveList() -> [AudioTrack] {
        if let activePlaylist = activePlaylist {
            let list = PlaylistManager.shared.tracks(for: activePlaylist, allTracks: tracks)
            return list.isEmpty ? tracks : list
        }
        return tracks
    }
    
    private func prepareTrack(_ track: AudioTrack, autoPlay: Bool) {
        removeTimeObserver()
        self.currentTrack = track
        
        let activeList = currentActiveList()
        if let index = activeList.firstIndex(where: { $0.id == track.id }) {
            currentTrackIndex = index
        }
        
        let playerItem = AVPlayerItem(url: track.url)
        self.player = AVPlayer(playerItem: playerItem)
        
        self.duration = track.duration
        self.currentTime = 0
        
        addTimeObserver()
        
        if autoPlay {
            play()
        } else {
            isPlaying = false
            updateNowPlayingInfo()
        }
    }
    
    func play() {
        guard let player = player else {
            if let first = currentActiveList().first {
                prepareTrack(first, autoPlay: true)
            }
            return
        }
        player.play()
        isPlaying = true
        updateNowPlayingInfo()
    }
    
    func pause() {
        player?.pause()
        isPlaying = false
        updateNowPlayingInfo()
    }
    
    func togglePlayPause() {
        if isPlaying {
            pause()
        } else {
            play()
        }
    }
    
    func nextTrack() {
        let activeList = currentActiveList()
        guard !activeList.isEmpty else { return }
        
        if playbackMode == .repeatOne {
            seek(to: 0)
            play()
            return
        }
        
        let isShuffled = (playbackMode == .shuffle)
        let listIndices = isShuffled ? shuffledIndices : Array(0..<activeList.count)
        
        guard let currentPos = listIndices.firstIndex(of: currentTrackIndex) else {
            if let first = activeList.first { prepareTrack(first, autoPlay: true) }
            return
        }
        
        let nextPos = currentPos + 1
        if nextPos < listIndices.count {
            let nextIndex = listIndices[nextPos]
            if nextIndex < activeList.count {
                prepareTrack(activeList[nextIndex], autoPlay: true)
            }
        } else {
            let firstIndex = listIndices[0]
            if firstIndex < activeList.count {
                prepareTrack(activeList[firstIndex], autoPlay: true)
            }
        }
    }
    
    func previousTrack() {
        let activeList = currentActiveList()
        guard !activeList.isEmpty else { return }
        
        if currentTime > 3.0 {
            seek(to: 0)
            return
        }
        
        let isShuffled = (playbackMode == .shuffle)
        let listIndices = isShuffled ? shuffledIndices : Array(0..<activeList.count)
        
        guard let currentPos = listIndices.firstIndex(of: currentTrackIndex) else {
            return
        }
        
        let prevPos = currentPos - 1
        if prevPos >= 0 {
            let prevIndex = listIndices[prevPos]
            if prevIndex < activeList.count {
                prepareTrack(activeList[prevIndex], autoPlay: true)
            }
        } else {
            let lastIndex = listIndices[listIndices.count - 1]
            if lastIndex < activeList.count {
                prepareTrack(activeList[lastIndex], autoPlay: true)
            }
        }
    }
    
    func seek(to time: TimeInterval) {
        let targetTime = CMTime(seconds: time, preferredTimescale: 600)
        player?.seek(to: targetTime, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
            self?.currentTime = time
            self?.updateNowPlayingInfo()
        }
    }
    
    func cyclePlaybackMode() {
        switch playbackMode {
        case .sequential:
            playbackMode = .shuffle
            shuffledIndices = Array(0..<currentActiveList().count).shuffled()
        case .shuffle:
            playbackMode = .repeatOne
        case .repeatOne:
            playbackMode = .sequential
        }
    }
    
    func setPlaybackMode(_ mode: PlaybackMode) {
        self.playbackMode = mode
        if mode == .shuffle {
            shuffledIndices = Array(0..<currentActiveList().count).shuffled()
        }
    }
    
    // MARK: - Time Observer
    private func addTimeObserver() {
        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserverToken = player?.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self = self else { return }
            let seconds = CMTimeGetSeconds(time)
            if seconds.isNormal || seconds == 0 {
                self.currentTime = seconds
                self.updateNowPlayingInfo()
            }
        }
    }
    
    private func removeTimeObserver() {
        if let token = timeObserverToken {
            player?.removeTimeObserver(token)
            timeObserverToken = nil
        }
    }
}
