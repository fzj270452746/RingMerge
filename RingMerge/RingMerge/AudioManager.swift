import AVFoundation
import AudioToolbox
import Foundation

/// 管理本地音效反馈和循环背景音乐。
final class AudioManager {
    static let shared = AudioManager()

    private let saveManager = SaveManager.shared
    private var backgroundPlayer: AVAudioPlayer?

    /// 按当前音乐设置启动或停止背景音乐。
    func updateBackgroundMusic() {
        guard saveManager.musicEnabled else {
            stopBackgroundMusic()
            return
        }
        playBackgroundMusic()
    }

    /// 播放本地背景音乐并设置为无限循环。
    private func playBackgroundMusic() {
        if let backgroundPlayer {
            if !backgroundPlayer.isPlaying {
                backgroundPlayer.play()
            }
            return
        }

        guard let url = Bundle.main.url(forResource: "bggg", withExtension: "m4a") else {
            return
        }

        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.volume = 0.45
            player.prepareToPlay()
            player.play()
            backgroundPlayer = player
        } catch {
        }
    }

    /// 停止背景音乐并释放播放器。
    func stopBackgroundMusic() {
        backgroundPlayer?.stop()
        backgroundPlayer = nil
    }

    /// 播放麻将牌点击反馈，使用系统短促敲击音模拟牌面触感。
    func playTileTap() {
        guard saveManager.soundEnabled else { return }
        AudioServicesPlaySystemSound(1104)
    }

    /// 播放成功消除反馈。
    func playMatch() {
        guard saveManager.soundEnabled else { return }
        AudioServicesPlaySystemSound(1104)
    }

    /// 播放错误选择反馈。
    func playError() {
        guard saveManager.soundEnabled else { return }
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        AudioServicesPlaySystemSound(1053)
    }

    /// 播放刷新反馈。
    func playRefresh() {
        guard saveManager.soundEnabled else { return }
        AudioServicesPlaySystemSound(1151)
    }
}
