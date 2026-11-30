import Foundation
import Combine
import UIKit

class YouTubeDownloadManager: ObservableObject {
    static let shared = YouTubeDownloadManager()
    
    @Published var isDownloading: Bool = false
    @Published var downloadProgress: Double = 0.0
    @Published var statusMessage: String = ""
    @Published var lastDownloadedTrack: AudioTrack? = nil
    
    // Cobalt / yt-dlp API instances (Açık kaynak, güvenilir video/audio extraction endpointleri)
    private let defaultApiEndpoint = "https://api.cobalt.tools"
    
    // İndirilen MP3'lerin kaydedileceği yerel Müzikler dizini
    var downloadsDirectory: URL {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        let documentsDirectory = paths[0]
        let musicFolder = documentsDirectory.appendingPathComponent("Downloaded_Music", isDirectory: true)
        
        if !FileManager.default.fileExists(atPath: musicFolder.path) {
            try? FileManager.default.createDirectory(at: musicFolder, withIntermediateDirectories: true, attributes: nil)
        }
        return musicFolder
    }
    
    func downloadAudio(from urlString: String, customServerUrl: String? = nil, completion: @escaping (Result<URL, Error>) -> Void) {
        let trimmedURL = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let _ = URL(string: trimmedURL), (trimmedURL.contains("youtube.com") || trimmedURL.contains("youtu.be")) else {
            DispatchQueue.main.async {
                self.statusMessage = "Geçersiz YouTube linki!"
            }
            completion(.failure(NSError(domain: "InvalidURL", code: 400, userInfo: [NSLocalizedDescriptionKey: "Lütfen geçerli bir YouTube video linki girin."])))
            return
        }
        
        DispatchQueue.main.async {
            self.isDownloading = true
            self.downloadProgress = 0.1
            self.statusMessage = "YouTube ses akışı alınıyor..."
        }
        
        let serverBase = (customServerUrl?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false) ? customServerUrl! : defaultApiEndpoint
        
        guard let apiURL = URL(string: "\(serverBase)/") else {
            self.finishWithError("Sunucu URL hatası", completion: completion)
            return
        }
        
        var request = URLRequest(url: apiURL)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue("application/json", forHTTPHeaderField: "Accept")
        
        let payload: [String: Any] = [
            "url": trimmedURL,
            "downloadMode": "audio",
            "audioFormat": "mp3",
            "audioBitrate": "320"
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload, options: [])
        } catch {
            self.finishWithError("İstek hazırlanamadı", completion: completion)
            return
        }
        
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }
            
            if let error = error {
                self.finishWithError("Bağlantı hatası: \(error.localizedDescription)", completion: completion)
                return
            }
            
            guard let data = data else {
                self.finishWithError("Sunucudan yanıt alınamadı", completion: completion)
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    // Cobalt status kontrolü
                    if let status = json["status"] as? String, (status == "stream" || status == "redirect" || status == "tunnel"), let downloadUrlStr = json["url"] as? String, let downloadURL = URL(string: downloadUrlStr) {
                        
                        let filename = (json["filename"] as? String) ?? "YouTube_Track_\(Int(Date().timeIntervalSince1970)).mp3"
                        self.downloadFile(from: downloadURL, filename: filename, completion: completion)
                    } else if let errorObj = json["error"] as? [String: Any], let errorMsg = errorObj["code"] as? String {
                        self.finishWithError("İndirme hatası: \(errorMsg)", completion: completion)
                    } else if let directUrlStr = json["url"] as? String, let directURL = URL(string: directUrlStr) {
                        let filename = (json["filename"] as? String) ?? "YouTube_Track_\(Int(Date().timeIntervalSince1970)).mp3"
                        self.downloadFile(from: directURL, filename: filename, completion: completion)
                    } else {
                        self.finishWithError("Ses bağlantısı çözülemedi.", completion: completion)
                    }
                }
            } catch {
                self.finishWithError("JSON ayrıştırma hatası", completion: completion)
            }
        }.resume()
    }
    
    private func downloadFile(from streamURL: URL, filename: String, completion: @escaping (Result<URL, Error>) -> Void) {
        DispatchQueue.main.async {
            self.statusMessage = "MP3 indiriliyor..."
            self.downloadProgress = 0.4
        }
        
        var cleanFilename = filename.replacingOccurrences(of: "/", with: "-")
        if !cleanFilename.lowercased().hasSuffix(".mp3") {
            cleanFilename += ".mp3"
        }
        
        let destinationURL = self.downloadsDirectory.appendingPathComponent(cleanFilename)
        
        // Eğer dosya zaten varsa sil
        if FileManager.default.fileExists(atPath: destinationURL.path) {
            try? FileManager.default.removeItem(at: destinationURL)
        }
        
        let downloadTask = URLSession.shared.downloadTask(with: streamURL) { [weak self] tempLocalURL, response, error in
            guard let self = self else { return }
            
            if let error = error {
                self.finishWithError("Dosya indirme hatası: \(error.localizedDescription)", completion: completion)
                return
            }
            
            guard let tempLocalURL = tempLocalURL else {
                self.finishWithError("İndirilen geçici dosya bulunamadı", completion: completion)
                return
            }
            
            do {
                try FileManager.default.moveItem(at: tempLocalURL, to: destinationURL)
                
                DispatchQueue.main.async {
                    self.downloadProgress = 1.0
                    self.statusMessage = "Başarıyla İndirildi!"
                    self.isDownloading = false
                    
                    // AudioManager'a yeni parçayı ekle ve tara
                    AudioManager.shared.loadTracks(from: AudioManager.shared.activeFolderURL ?? self.downloadsDirectory)
                    completion(.success(destinationURL))
                }
            } catch {
                self.finishWithError("Dosya kaydedilemedi: \(error.localizedDescription)", completion: completion)
            }
        }
        
        downloadTask.resume()
    }
    
    private func finishWithError(_ message: String, completion: @escaping (Result<URL, Error>) -> Void) {
        DispatchQueue.main.async {
            self.statusMessage = message
            self.isDownloading = false
            self.downloadProgress = 0.0
            completion(.failure(NSError(domain: "DownloadError", code: 500, userInfo: [NSLocalizedDescriptionKey: message])))
        }
    }
}
