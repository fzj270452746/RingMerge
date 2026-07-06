import Combine
import Foundation

/// 管理当前局分数、连击、速度奖励和完美局状态。
final class ScoreManager: ObservableObject {
    @Published var score = 0
    @Published var combo = 0
    @Published var bestCombo = 0
    @Published var tripleMatches = 0
    @Published var sequenceMatches = 0
    @Published var mistakes = 0
    @Published var floatingMessage = ""

    private var lastMatchTime: TimeInterval = 0

    /// 重置当前局得分状态。
    func reset() {
        score = 0
        combo = 0
        bestCombo = 0
        tripleMatches = 0
        sequenceMatches = 0
        mistakes = 0
        floatingMessage = ""
        lastMatchTime = 0
    }

    /// 根据消除结果计算得分，并返回本次总得分。
    @discardableResult
    func apply(match: MatchResult, containsDoubleScore: Bool, now: TimeInterval) -> Int {
        guard match.isMatch else { return 0 }
        combo += 1
        bestCombo = max(bestCombo, combo)
        if match.isTriple { tripleMatches += 1 }
        if match.isSequence { sequenceMatches += 1 }

        let comboBonus = 50 * combo
        let speedBonus = lastMatchTime > 0 && now - lastMatchTime <= 3.0 ? 100 : 0
        let multiplier = containsDoubleScore ? 2 : 1
        let gained = (match.baseScore + comboBonus + speedBonus) * multiplier
        score += gained
        lastMatchTime = now

        floatingMessage = match.isTriple ? "Triple Match!" : "Sequence!"
        if combo >= 5 {
            floatingMessage += " Combo x\(combo)!"
        }
        return gained
    }

    /// 记录错误选择并清空部分连击。
    func applyMistake() {
        mistakes += 1
        combo = max(0, combo - 1)
        floatingMessage = "Try Again"
    }

    /// 自动刷新时重置连击但不扣分。
    func applyRefreshPenalty() {
        combo = 0
        floatingMessage = "No moves found. Refreshing rings..."
    }

    /// 计算无失误通关奖励。
    func perfectBonusIfNeeded() -> Int {
        guard mistakes == 0 else { return 0 }
        score += 500
        floatingMessage = "Perfect!"
        return 500
    }
}
