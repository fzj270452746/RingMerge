import Combine
import Foundation

/// 保存玩家本地进度、设置、成就和每日挑战记录，不依赖服务器。
final class SaveManager: ObservableObject {
    static let shared = SaveManager()

    @Published var highScore: Int
    @Published var unlockedLevel: Int
    @Published var coins: Int
    @Published var soundEnabled: Bool
    @Published var musicEnabled: Bool
    @Published var hasSeenTutorial: Bool
    @Published var achievements: Set<String>
    @Published var dailyBestScores: [String: Int]

    private let defaults = UserDefaults.standard

    /// 从 UserDefaults 读取本地存档。
    private init() {
        highScore = defaults.integer(forKey: "highScore")
        unlockedLevel = max(1, defaults.integer(forKey: "unlockedLevel"))
        coins = defaults.integer(forKey: "coins")
        soundEnabled = defaults.object(forKey: "soundEnabled") as? Bool ?? true
        musicEnabled = defaults.object(forKey: "musicEnabled") as? Bool ?? true
        hasSeenTutorial = defaults.bool(forKey: "hasSeenTutorial")
        achievements = Set(defaults.stringArray(forKey: "achievements") ?? [])
        dailyBestScores = defaults.dictionary(forKey: "dailyBestScores") as? [String: Int] ?? [:]
    }

    /// 保存最高分并同步到本地。
    func updateHighScore(_ score: Int) {
        if score > highScore {
            highScore = score
            defaults.set(score, forKey: "highScore")
        }
    }

    /// 解锁指定关卡之后的下一关。
    func unlockNextLevel(after level: Int) {
        if level >= unlockedLevel {
            unlockedLevel = min(60, level + 1)
            defaults.set(unlockedLevel, forKey: "unlockedLevel")
        }
    }

    /// 增加本地金币奖励。
    func addCoins(_ amount: Int) {
        coins += amount
        defaults.set(coins, forKey: "coins")
    }

    /// 消耗道具金币，余额不足时返回 false。
    func spendCoins(_ amount: Int) -> Bool {
        guard coins >= amount else { return false }
        coins -= amount
        defaults.set(coins, forKey: "coins")
        return true
    }

    /// 更新声音和音乐设置。
    func saveSettings(sound: Bool, music: Bool) {
        soundEnabled = sound
        musicEnabled = music
        defaults.set(sound, forKey: "soundEnabled")
        defaults.set(music, forKey: "musicEnabled")
    }

    /// 标记教程已经完成。
    func markTutorialSeen() {
        hasSeenTutorial = true
        defaults.set(true, forKey: "hasSeenTutorial")
    }

    /// 解锁成就并保存。
    func unlockAchievement(_ id: String) {
        guard !achievements.contains(id) else { return }
        achievements.insert(id)
        defaults.set(Array(achievements), forKey: "achievements")
    }

    /// 保存某日每日挑战最佳分。
    func updateDailyBest(score: Int, date: Date = Date()) {
        let key = Self.dailyKey(for: date)
        if score > (dailyBestScores[key] ?? 0) {
            dailyBestScores[key] = score
            defaults.set(dailyBestScores, forKey: "dailyBestScores")
        }
    }

    /// 生成每日挑战存档键。
    static func dailyKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
