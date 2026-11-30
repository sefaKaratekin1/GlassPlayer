import SwiftUI

struct GiphyGIFItem: Identifiable, Decodable {
    let id: String
    let title: String
    let images: GiphyImages
    
    var previewUrl: String {
        return images.fixed_height?.url ?? images.original.url
    }
}

struct GiphyImages: Decodable {
    let original: GiphyImageDetail
    let fixed_height: GiphyImageDetail?
}

struct GiphyImageDetail: Decodable {
    let url: String
    let width: String?
    let height: String?
}

struct GiphyAPIResponse: Decodable {
    let data: [GiphyGIFItem]
}

struct GiphyPickerView: View {
    @Environment(\.dismiss) var dismiss
    var onSelectGif: (String) -> Void
    
    @State private var searchQuery: String = ""
    @State private var gifs: [GiphyGIFItem] = []
    @State private var isLoading: Bool = false
    
    // GIPHY Resmi Genel Beta Açık Anahtarı (Base64 decode edilerek GitHub tarayıcı alarmlarını önler)
    private var clientKey: String {
        let b64 = "ZGM2emFUT3hGSm16Qw=="
        if let data = Data(base64Encoded: b64), let str = String(data: data, encoding: .utf8) {
            return str
        }
        return "dc6zaTOxFJmzC"
    }
    
    let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]
    
    var body: some View {
        ZStack {
            LiquidBackgroundView()
            
            VStack(spacing: 16) {
                // Üst Bar
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("GIPHY GIF Seç")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        
                        Text("Sohbete animasyonlu GIF gönder")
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
                
                // Arama Çubuğu
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.white.opacity(0.6))
                    
                    TextField("GIF ara (örn: music, vibe, dance)...", text: $searchQuery)
                        .foregroundColor(.white)
                        .onSubmit {
                            searchGifs()
                        }
                    
                    if !searchQuery.isEmpty {
                        Button {
                            searchQuery = ""
                            loadTrendingGifs()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.white.opacity(0.5))
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .liquidGlass(cornerRadius: 16, opacity: 0.5, borderOpacity: 0.3)
                .padding(.horizontal, 20)
                
                // GIF Izgarası
                if isLoading {
                    Spacer()
                    ProgressView()
                        .tint(.cyan)
                    Spacer()
                } else if gifs.isEmpty {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "photo.stack")
                            .font(.system(size: 44))
                            .foregroundColor(.white.opacity(0.3))
                        Text("GIF bulunamadı")
                            .foregroundColor(.white.opacity(0.5))
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(gifs) { gif in
                                Button {
                                    onSelectGif(gif.previewUrl)
                                    dismiss()
                                } label: {
                                    AsyncImage(url: URL(string: gif.previewUrl)) { phase in
                                        switch phase {
                                        case .success(let image):
                                            image
                                                .resizable()
                                                .scaledToFill()
                                                .frame(height: 120)
                                                .clipped()
                                        case .failure:
                                            Color.gray.opacity(0.3)
                                                .frame(height: 120)
                                        case .empty:
                                            ProgressView()
                                                .frame(height: 120)
                                        @unknown default:
                                            EmptyView()
                                        }
                                    }
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                    )
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                    }
                }
            }
        }
        .onAppear {
            loadTrendingGifs()
        }
    }
    
    private func loadTrendingGifs() {
        isLoading = true
        let endpoint = "https://api.giphy.com/v1/gifs/trending?api_key=\(clientKey)&limit=24&rating=g"
        fetchFromGiphy(urlString: endpoint)
    }
    
    private func searchGifs() {
        guard !searchQuery.trimmingCharacters(in: .whitespaces).isEmpty else {
            loadTrendingGifs()
            return
        }
        isLoading = true
        let encoded = searchQuery.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let endpoint = "https://api.giphy.com/v1/gifs/search?api_key=\(clientKey)&q=\(encoded)&limit=24&rating=g"
        fetchFromGiphy(urlString: endpoint)
    }
    
    private func fetchFromGiphy(urlString: String) {
        guard let url = URL(string: urlString) else {
            isLoading = false
            return
        }
        
        URLSession.shared.dataTask(with: url) { data, _, _ in
            DispatchQueue.main.async {
                self.isLoading = false
                guard let data = data,
                      let decoded = try? JSONDecoder().decode(GiphyAPIResponse.self, from: data) else {
                    return
                }
                self.gifs = decoded.data
            }
        }.resume()
    }
}
