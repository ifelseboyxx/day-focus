import AudioToolbox
import Foundation

/// Plays cached macOS system feedback sounds via AudioToolbox without allocating NSSound instances per event.
@MainActor
enum FeedbackPlayer {
    enum SoundKind: String {
        case completion = "Pop"
        case reminder = "Glass"
        case subtle = "Tink"

        fileprivate var url: URL {
            URL(fileURLWithPath: "/System/Library/Sounds/\(rawValue).aiff")
        }
    }

    // 0 acts as a negative cache sentinel when a system sound file is missing or unavailable.
    private static var soundIDs: [SoundKind: SystemSoundID] = [:]

    static func play(_ kind: SoundKind) {
        let soundID = resolveSoundID(for: kind)
        guard soundID != 0 else { return }
        AudioServicesPlaySystemSound(soundID)
    }

    private static func resolveSoundID(for kind: SoundKind) -> SystemSoundID {
        if let cached = soundIDs[kind] {
            return cached
        }
        let url = kind.url
        guard FileManager.default.fileExists(atPath: url.path) else {
            soundIDs[kind] = 0
            return 0
        }
        var soundID: SystemSoundID = 0
        let status = AudioServicesCreateSystemSoundID(url as CFURL, &soundID)
        let resolved: SystemSoundID = (status == kAudioServicesNoError && soundID != 0) ? soundID : 0
        soundIDs[kind] = resolved
        return resolved
    }
}
