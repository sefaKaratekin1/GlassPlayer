import Foundation
import Combine

class CloudService: ObservableObject {
    static let shared = CloudService()
    
    // Kullanıcının ücretsiz sunucu adresi (Render, Vercel, Railway veya Glitch)
    // Varsayılan olarak yerel veya uzak sunucu URL'si girilebilir
    @Published var serverBaseUrl: String {
        didSet {
            UserDefaults.standard.set(serverBaseUrl, forKey: "GlassPlayer_ServerBaseUrl")
        }
    }
    
    @Published var isOnline: Bool = false
    
    private init() {
        self.serverBaseUrl = UserDefaults.standard.string(forKey: "GlassPlayer_ServerBaseUrl") ?? "https://glassplayer-backend.onrender.com"
        checkServerHealth()
    }
    
    func checkServerHealth() {
        guard let url = URL(string: "\(serverBaseUrl)/api/health") else {
            self.isOnline = false
            return
        }
        
        var request = URLRequest(url: url)
        request.timeoutInterval = 4.0
        
        URLSession.shared.dataTask(with: request) { [weak self] data, response, _ in
            DispatchQueue.main.async {
                if let http = response as? HTTPURLResponse, http.statusCode == 200 {
                    self?.isOnline = true
                } else {
                    self?.isOnline = false
                }
            }
        }.resume()
    }
    
    // MARK: - Generic REST Request
    func post<T: Codable, U: Codable>(endpoint: String, body: T, completion: @escaping (Result<U, Error>) -> Void) {
        guard let url = URL(string: "\(serverBaseUrl)\(endpoint)") else {
            completion(.failure(NSError(domain: "URLError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Geçersiz sunucu adresi"])))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 10.0
        
        do {
            request.httpBody = try JSONEncoder().encode(body)
        } catch {
            completion(.failure(error))
            return
        }
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            guard let data = data else {
                completion(.failure(NSError(domain: "NoData", code: 404, userInfo: nil)))
                return
            }
            do {
                let decoded = try JSONDecoder().decode(U.self, data: data)
                completion(.success(decoded))
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }
    
    func get<U: Codable>(endpoint: String, completion: @escaping (Result<U, Error>) -> Void) {
        guard let url = URL(string: "\(serverBaseUrl)\(endpoint)") else {
            completion(.failure(NSError(domain: "URLError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Geçersiz sunucu adresi"])))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 8.0
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            guard let data = data else {
                completion(.failure(NSError(domain: "NoData", code: 404, userInfo: nil)))
                return
            }
            do {
                let decoded = try JSONDecoder().decode(U.self, data: data)
                completion(.success(decoded))
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }
}
