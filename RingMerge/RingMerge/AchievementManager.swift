import Foundation

/// 表示一个本地成就条目。
struct Achievement: Identifiable {
    let id: String
    let title: String
    let description: String
}

/// 管理成就定义和解锁判断。
final class AchievementManager {
    static let shared = AchievementManager()

    let achievements: [Achievement] = [
        Achievement(id: "first_merge", title: "First Merge", description: "Complete your first match."),
        Achievement(id: "triple_master", title: "Triple Master", description: "Clear 25 Triple Matches."),
        Achievement(id: "sequence_expert", title: "Sequence Expert", description: "Clear 50 Sequence Matches."),
        Achievement(id: "combo_legend", title: "Combo Legend", description: "Reach combo x10."),
        Achievement(id: "ring_controller", title: "Ring Controller", description: "Complete 10 levels."),
        Achievement(id: "daily_winner", title: "Daily Winner", description: "Finish a Daily Challenge."),
        Achievement(id: "zen_player", title: "Zen Player", description: "Play Zen Mode.")
    ]

    private let saveManager = SaveManager.shared

    /// 检查当前局数据并解锁对应成就。
    func evaluate(scoreManager: ScoreManager, completedLevel: Int?, mode: GameMode) {
        if scoreManager.tripleMatches + scoreManager.sequenceMatches > 0 {
            saveManager.unlockAchievement("first_merge")
        }
        if scoreManager.tripleMatches >= 25 {
            saveManager.unlockAchievement("triple_master")
        }
        if scoreManager.sequenceMatches >= 50 {
            saveManager.unlockAchievement("sequence_expert")
        }
        if scoreManager.bestCombo >= 10 {
            saveManager.unlockAchievement("combo_legend")
        }
        if let completedLevel, completedLevel >= 10 {
            saveManager.unlockAchievement("ring_controller")
        }
        if mode == .daily {
            saveManager.unlockAchievement("daily_winner")
        }
        if mode == .zen {
            saveManager.unlockAchievement("zen_player")
        }
    }

    /// 判断指定成就是否已经解锁。
    func isUnlocked(_ achievement: Achievement) -> Bool {
        saveManager.achievements.contains(achievement.id)
    }
}
