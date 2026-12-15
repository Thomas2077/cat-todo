import Foundation
import AVFoundation
import UserNotifications

enum AlarmSoundOption: String, CaseIterable, Identifiable {
    case meowChime = "batong_meow_chime"
    case musicBox = "music_box_lullaby"
    case windChime = "gentle_purr_bell"

    var id: String { rawValue }

    var fileName: String { "\(rawValue).wav" }

    var title: String {
        switch self {
        case .meowChime: return L10n.tr("alarm.sound.meow")
        case .musicBox: return L10n.tr("alarm.sound.musicbox")
        case .windChime: return L10n.tr("alarm.sound.windchime")
        }
    }

    var notificationSound: UNNotificationSound {
        UNNotificationSound(named: UNNotificationSoundName(rawValue: fileName))
    }
}

@MainActor
final class AlarmSoundPlayer {
    static let shared = AlarmSoundPlayer()
    private var player: AVAudioPlayer?

    func play(_ option: AlarmSoundOption) {
        guard let url = Bundle.main.url(forResource: option.rawValue, withExtension: "wav") else {
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            let audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer.volume = 1.0
            audioPlayer.prepareToPlay()
            audioPlayer.play()
            self.player = audioPlayer
        } catch {
            // Silently fall back if audio session is unavailable
        }
    }

    func stop() {
        player?.stop()
        player = nil
    }
}
