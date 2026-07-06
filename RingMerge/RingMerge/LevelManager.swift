import Combine
import Foundation

/// 表示关卡模式，覆盖经典步数、限时冲刺、禅模式和每日挑战。
enum GameMode: String, Codable, CaseIterable, Identifiable {
    case classic
    case timeRush
    case zen
    case daily

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: return "Classic Mode"
        case .timeRush: return "Time Rush"
        case .zen: return "Zen Mode"
        case .daily: return "Daily Challenge"
        }
    }
}

/// 表示一个可游玩的关卡配置，包含目标、限制、速度和特殊牌概率。
struct LevelConfig: Identifiable, Codable {
    let id: Int
    let mode: GameMode
    let targetScore: Int
    let targetTriples: Int
    let targetCombo: Int
    let moves: Int
    let timeLimit: Int
    let tileCount: Int
    let speedMultiplier: Double
    let specialChance: Double

    var goalText: String {
        if targetTriples > 0 { return "Clear \(targetTriples) Triple Matches" }
        if targetCombo > 0 { return "Keep combo above \(targetCombo)" }
        return "Reach \(targetScore) points"
    }
}

/// 管理 60 个渐进关卡和每日挑战配置。
final class LevelManager: ObservableObject {
    static let shared = LevelManager()

    let levels: [LevelConfig]

    /// 初始化并生成全部关卡。
    init() {
        self.levels = (1...60).map { level in
            let mode: GameMode = level % 10 == 0 ? .timeRush : .classic
            let targetTriples = level % 8 == 0 ? max(2, level / 8 + 2) : 0
            let targetCombo = level % 13 == 0 ? 5 + level / 13 : 0
            return LevelConfig(
                id: level,
                mode: mode,
                targetScore: 900 + level * 170,
                targetTriples: targetTriples,
                targetCombo: targetCombo,
                moves: max(18, 38 - level / 3),
                timeLimit: max(55, 110 - level),
                tileCount: min(16, 8 + level / 8),
                speedMultiplier: 1.0 + Double(level - 1) * 0.035,
                specialChance: min(0.22, 0.025 + Double(level) * 0.003)
            )
        }
    }

    /// 返回指定关卡配置，越界时回落到第一关。
    func config(for level: Int) -> LevelConfig {
        levels.first(where: { $0.id == level }) ?? levels[0]
    }

    /// 生成每日挑战配置，基于日期固定随机种子。
    func dailyConfig(for date: Date = Date()) -> LevelConfig {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 1
        let level = 20 + day % 30
        let base = config(for: level)
        return LevelConfig(
            id: 1000 + day,
            mode: .daily,
            targetScore: base.targetScore + 800,
            targetTriples: 0,
            targetCombo: 0,
            moves: 36,
            timeLimit: 90,
            tileCount: base.tileCount,
            speedMultiplier: base.speedMultiplier + 0.15,
            specialChance: base.specialChance
        )
    }

    /// 为每日挑战生成稳定种子。
    func dailySeed(for date: Date = Date()) -> UInt64 {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd"
        return UInt64(formatter.string(from: date)) ?? 20260630
    }
}
