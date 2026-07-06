import Combine
import Foundation
import CoreGraphics

/// 表示游戏结束原因，用于 SwiftUI 结算页展示。
enum GameEndState: Equatable {
    case none
    case completed
    case failed
}

/// 管理单局游戏状态、圆环数据、道具、关卡目标和核心匹配算法。
final class GameManager: ObservableObject {
    @Published var rings: [RingModel] = []
    @Published var currentLevel: LevelConfig = LevelManager.shared.config(for: 1)
    @Published var movesRemaining = 0
    @Published var timeRemaining = 0
    @Published var endState: GameEndState = .none
    @Published var showRefreshMessage = false
    @Published var highlightedHintIDs: Set<UUID> = []

    let scoreManager = ScoreManager()
    private var generator = SeededRandomGenerator(seed: 1)
    private var freezeUntil: TimeInterval = 0
    private var slowUntil: TimeInterval = 0

    /// 开始一个关卡或模式，并生成三圈初始牌面。
    func start(level: LevelConfig, seed: UInt64? = nil) {
        currentLevel = level
        scoreManager.reset()
        movesRemaining = level.mode == .zen ? 999 : level.moves
        timeRemaining = level.mode == .zen ? 999 : level.timeLimit
        endState = .none
        highlightedHintIDs.removeAll()
        generator = SeededRandomGenerator(seed: seed ?? UInt64(level.id * 7919 + 17))

        let baseSpeeds = [0.42, 0.34, 0.28]
        let directions = [1.0, -1.0, 1.0]
        let names = ["Inner Ring", "Middle Ring", "Outer Ring"]
        let radii: [CGFloat] = [70, 128, 178]
        rings = (0..<3).map { index in
            RingModel(
                id: index,
                name: names[index],
                radius: radii[index],
                speed: baseSpeeds[index] * level.speedMultiplier,
                direction: directions[index],
                tileCount: level.tileCount + index * 2,
                generator: &generator,
                specialChance: level.specialChance
            )
        }
        ensurePlayableBoard(preferTriple: true)
    }

    /// 更新倒计时，时间归零时检查失败。
    func tickOneSecond() {
        guard endState == .none, currentLevel.mode != .zen else { return }
        timeRemaining = max(0, timeRemaining - 1)
        if currentLevel.mode == .timeRush || currentLevel.mode == .daily {
            evaluateEndState()
        }
    }

    /// 返回当前速度倍率，处理减速道具和冻结效果。
    func speedScale(at time: TimeInterval) -> Double {
        if time < freezeUntil { return 0 }
        if time < slowUntil { return 0.45 }
        return 1
    }

    /// 对指定 tile id 设置选中状态。
    func setSelected(tileID: UUID, selected: Bool) {
        for ringIndex in rings.indices {
            if let tileIndex = rings[ringIndex].tiles.firstIndex(where: { $0.id == tileID }) {
                rings[ringIndex].tiles[tileIndex].isSelected = selected
                return
            }
        }
    }

    /// 处理一次成功消除后的补牌、特殊牌效果和关卡进度。
    func consumeMatchedTiles(_ selected: [TileModel], now: TimeInterval) -> Int {
        let result = evaluateMatch(selected)
        guard result.isMatch else { return 0 }
        let containsDouble = selected.contains { $0.type == .doubleScore }
        let gained = scoreManager.apply(match: result, containsDoubleScore: containsDouble, now: now)
        movesRemaining = max(0, movesRemaining - 1)

        for tile in selected {
            replaceTile(tile)
        }
        applySpecialEffects(from: selected, now: now)
        highlightedHintIDs.removeAll()
        ensurePlayableBoard(preferTriple: false)
        evaluateEndState()
        return gained
    }

    /// 处理一次错误选择。
    func registerFailedSelection() {
        scoreManager.applyMistake()
        movesRemaining = max(0, movesRemaining - 1)
        evaluateEndState()
    }

    /// 判断三张牌是否符合三个不同圆环、Triple 或 Sequence 规则。
    func evaluateMatch(_ tiles: [TileModel]) -> MatchResult {
        guard tiles.count == 3, Set(tiles.map(\.ringIndex)).count == 3 else {
            return .failed
        }
        let values = tiles.map { $0.type == .wild ? nil : $0.value }
        let usesWild = values.contains { $0 == nil }

        if canFormTriple(values: values) {
            return MatchResult(isMatch: true, isTriple: true, isSequence: false, usesWild: usesWild, baseScore: 300)
        }
        if canFormSequence(values: values) {
            return MatchResult(isMatch: true, isTriple: false, isSequence: true, usesWild: usesWild, baseScore: 150)
        }
        return .failed
    }

    /// 遍历三圈所有组合，返回第一个可消除组合。
    func firstAvailableMove() -> [TileModel]? {
        guard rings.count == 3 else { return nil }
        for inner in rings[0].tiles {
            for middle in rings[1].tiles {
                for outer in rings[2].tiles {
                    let combo = [inner, middle, outer]
                    if evaluateMatch(combo).isMatch {
                        return combo
                    }
                }
            }
        }
        return nil
    }

    /// 使用 Hint 道具，高亮一个可行组合。
    func useHint() {
        guard SaveManager.shared.spendCoins(20), let move = firstAvailableMove() else { return }
        highlightedHintIDs = Set(move.map(\.id))
    }

    /// 使用 Slow Time 道具，降低圆环速度 5 秒。
    func useSlowTime(now: TimeInterval) {
        guard SaveManager.shared.spendCoins(30) else { return }
        slowUntil = now + 5
    }

    /// 使用 Ring Freeze 道具，暂停所有圆环 3 秒。
    func useRingFreeze(now: TimeInterval) {
        guard SaveManager.shared.spendCoins(35) else { return }
        freezeUntil = now + 3
    }

    /// 使用 Lucky Refresh 道具，刷新并保证出现 Triple Match。
    func useLuckyRefresh() {
        guard SaveManager.shared.spendCoins(40) else { return }
        refreshAllRings(preferTriple: true)
    }

    /// 完成或失败时写入本地进度和成就。
    func finalizeIfNeeded() {
        SaveManager.shared.updateHighScore(scoreManager.score)
        if endState == .completed {
            if currentLevel.mode == .daily {
                SaveManager.shared.updateDailyBest(score: scoreManager.score)
            } else if currentLevel.mode == .classic || currentLevel.mode == .timeRush {
                SaveManager.shared.unlockNextLevel(after: currentLevel.id)
            }
            SaveManager.shared.addCoins(max(10, scoreManager.score / 200))
            AchievementManager.shared.evaluate(scoreManager: scoreManager, completedLevel: currentLevel.id, mode: currentLevel.mode)
        }
    }

    /// 判断普通数值和 Wild 牌是否能组成 Triple。
    private func canFormTriple(values: [Int?]) -> Bool {
        let concrete = values.compactMap { $0 }
        return Set(concrete).count <= 1
    }

    /// 判断普通数值和 Wild 牌是否能组成连续三数。
    private func canFormSequence(values: [Int?]) -> Bool {
        let concrete = values.compactMap { $0 }
        for start in 1...7 {
            let sequence = Set([start, start + 1, start + 2])
            if concrete.allSatisfy({ sequence.contains($0) }) && Set(concrete).count == concrete.count {
                return true
            }
        }
        return false
    }

    /// 替换一张已消除的牌，保留原角度和圆环位置。
    private func replaceTile(_ tile: TileModel) {
        guard rings.indices.contains(tile.ringIndex),
              let index = rings[tile.ringIndex].tiles.firstIndex(where: { $0.id == tile.id }) else { return }
        rings[tile.ringIndex].tiles[index] = TileFactory.makeTile(
            ringIndex: tile.ringIndex,
            angle: tile.angle,
            generator: &generator,
            specialChance: currentLevel.specialChance
        )
    }

    /// 根据消除的特殊牌触发额外效果。
    private func applySpecialEffects(from tiles: [TileModel], now: TimeInterval) {
        if tiles.contains(where: { $0.type == .freeze }) {
            freezeUntil = now + 3
        }
        if tiles.contains(where: { $0.type == .shuffle }) {
            shuffleRing(tiles.randomElement()?.ringIndex ?? 0)
        }
        if tiles.contains(where: { $0.type == .bomb }) {
            for tile in tiles {
                replaceNeighborTiles(around: tile)
            }
        }
    }

    /// 替换指定牌相邻的两张牌，形成 Bomb Tile 的额外清除反馈。
    private func replaceNeighborTiles(around tile: TileModel) {
        guard rings.indices.contains(tile.ringIndex),
              let index = rings[tile.ringIndex].tiles.firstIndex(where: { $0.id == tile.id }) else { return }
        let count = rings[tile.ringIndex].tiles.count
        for neighbor in [(index - 1 + count) % count, (index + 1) % count] {
            let old = rings[tile.ringIndex].tiles[neighbor]
            rings[tile.ringIndex].tiles[neighbor] = TileFactory.makeTile(
                ringIndex: tile.ringIndex,
                angle: old.angle,
                generator: &generator,
                specialChance: currentLevel.specialChance
            )
        }
    }

    /// 重新排列某一圈的牌面角度。
    private func shuffleRing(_ ringIndex: Int) {
        guard rings.indices.contains(ringIndex) else { return }
        rings[ringIndex].tiles.shuffle(using: &generator)
        let count = rings[ringIndex].tiles.count
        for index in rings[ringIndex].tiles.indices {
            rings[ringIndex].tiles[index].angle = (Double.pi * 2.0 / Double(count)) * Double(index)
        }
    }

    /// 检查局面是否有解，无解时自动刷新并展示提示。
    private func ensurePlayableBoard(preferTriple: Bool) {
        guard firstAvailableMove() == nil else { return }
        scoreManager.applyRefreshPenalty()
        showRefreshMessage = true
        refreshAllRings(preferTriple: preferTriple)
        AudioManager.shared.playRefresh()
    }

    /// 刷新三圈牌面，并强制植入一个可消除组合。
    private func refreshAllRings(preferTriple: Bool) {
        for ringIndex in rings.indices {
            for tileIndex in rings[ringIndex].tiles.indices {
                let angle = rings[ringIndex].tiles[tileIndex].angle
                rings[ringIndex].tiles[tileIndex] = TileFactory.makeTile(
                    ringIndex: ringIndex,
                    angle: angle,
                    generator: &generator,
                    specialChance: currentLevel.specialChance
                )
            }
        }
        injectGuaranteedMove(preferTriple: preferTriple)
    }

    /// 在三个圆环的第一张牌中植入一个 Triple 或 Sequence，保证刷新后可玩。
    private func injectGuaranteedMove(preferTriple: Bool) {
        guard rings.count == 3 else { return }
        let values = preferTriple ? [5, 5, 5] : [3, 4, 5]
        for ringIndex in 0..<3 where !rings[ringIndex].tiles.isEmpty {
            let angle = rings[ringIndex].tiles[0].angle
            rings[ringIndex].tiles[0] = TileModel(value: values[ringIndex], ringIndex: ringIndex, angle: angle, type: .normal)
        }
    }

    /// 检查当前关卡目标、步数和时间，更新结束状态。
    private func evaluateEndState() {
        guard endState == .none else { return }
        let reachedGoal = scoreManager.score >= currentLevel.targetScore
            || (currentLevel.targetTriples > 0 && scoreManager.tripleMatches >= currentLevel.targetTriples)
            || (currentLevel.targetCombo > 0 && scoreManager.bestCombo >= currentLevel.targetCombo)

        if reachedGoal {
            _ = scoreManager.perfectBonusIfNeeded()
            endState = .completed
            finalizeIfNeeded()
        } else if currentLevel.mode != .zen && (movesRemaining == 0 || timeRemaining == 0) {
            endState = .failed
            finalizeIfNeeded()
        }
    }
}
