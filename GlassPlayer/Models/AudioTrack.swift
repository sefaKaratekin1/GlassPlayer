import Foundation
import AVFoundation
import UIKit

struct AudioTrack: Identifiable, Equatable {
    let id: UUID = UUID()
    let url: URL
    let title: String
    let artist: String
    let duration: TimeInterval
    let artwork: UIImage?
    
    var formattedDuration: String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
