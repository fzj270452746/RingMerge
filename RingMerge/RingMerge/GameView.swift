import Combine
import SpriteKit
import SwiftUI

/// SwiftUI 游戏容器，负责 HUD、道具按钮、SpriteKit 场景和结算覆盖层。
struct GameView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var saveManager = SaveManager.shared
    @StateObject private var manager: GameManager
    @State private var scene: GameScene
    @State private var level: LevelConfig
    private let seed: UInt64?

    /// 使用关卡配置初始化游戏页面。
    init(level: LevelConfig, seed: UInt64? = nil) {
        let gameManager = GameManager()
        gameManager.start(level: level, seed: seed)
        _manager = StateObject(wrappedValue: gameManager)
        _scene = State(initialValue: GameScene(size: CGSize(width: 390, height: 720), manager: gameManager))
        _level = State(initialValue: level)
        self.seed = seed
    }

    var body: some View {
        ZStack {
            NeonBackground()
            SpriteView(scene: scene, options: [.allowsTransparency])
                .ignoresSafeArea()
            VStack(spacing: 8) {
                hud
                Spacer()
                selectedSlots
                powerUps
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            if manager.showRefreshMessage {
                Text("No moves found. Refreshing rings...")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding()
                    .background(.black.opacity(0.58), in: Capsule())
                    .transition(.scale.combined(with: .opacity))
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                            manager.showRefreshMessage = false
                        }
                    }
            }

            if manager.endState != .none {
                GameOverView(
                    manager: manager,
                    onRetry: restart,
                    onContinue: continueNext,
                    onMenu: { dismiss() }
                )
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarDarkSchemeCompatible()
        .onAppear {
            AudioManager.shared.updateBackgroundMusic()
        }
        .onDisappear {
            AudioManager.shared.stopBackgroundMusic()
        }
        .onChange(of: saveManager.musicEnabled) { _ in
            AudioManager.shared.updateBackgroundMusic()
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            manager.tickOneSecond()
        }
    }

    private var hud: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                CompactStat(title: "Score", value: "\(manager.scoreManager.score)")
                CompactStat(title: "Lv", value: level.mode == .daily ? "Daily" : "\(level.id)")
                CompactStat(title: "Moves", value: level.mode == .zen ? "--" : "\(manager.movesRemaining)")
                CompactStat(title: "Time", value: level.mode == .zen ? "--" : "\(manager.timeRemaining)")
                MusicToggleButton(isOn: saveManager.musicEnabled, action: toggleMusic)
            }
            HStack(spacing: 8) {
                Text("Combo x\(manager.scoreManager.combo)")
                Text("Coins \(saveManager.coins)")
                Text(level.goalText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.mint.opacity(0.92))
        }
        .padding(8)
        .background(.black.opacity(0.24), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.mint.opacity(0.24), lineWidth: 1))
    }

    private var selectedSlots: some View {
        HStack(spacing: 12) {
            ForEach(0..<3, id: \.self) { index in
                let tile = selectedTiles[safe: index]
                VStack(spacing: 4) {
                    Text(tile?.shortLabel ?? "+")
                        .font(.title3.weight(.heavy))
                    Text(index == 0 ? "Inner" : index == 1 ? "Middle" : "Outer")
                        .font(.caption2.weight(.bold))
                }
                .foregroundStyle(.white)
                .frame(width: 66, height: 50)
                .background(.white.opacity(tile == nil ? 0.08 : 0.18), in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(.mint.opacity(0.55), lineWidth: 1))
            }
        }
        .padding(.bottom, 2)
    }

    private var powerUps: some View {
        HStack(spacing: 10) {
            PowerUpButton(title: "Hint", cost: 20) { manager.useHint() }
            PowerUpButton(title: "Slow Time", cost: 30) { manager.useSlowTime(now: CACurrentMediaTime()) }
            PowerUpButton(title: "Ring Freeze", cost: 35) { manager.useRingFreeze(now: CACurrentMediaTime()) }
            PowerUpButton(title: "Lucky Refresh", cost: 40) { manager.useLuckyRefresh() }
        }
    }

    private var selectedTiles: [TileModel] {
        manager.rings.flatMap(\.tiles).filter(\.isSelected).sorted { $0.ringIndex < $1.ringIndex }
    }

    /// 切换游戏页背景音乐开关。
    private func toggleMusic() {
        saveManager.saveSettings(sound: saveManager.soundEnabled, music: !saveManager.musicEnabled)
    }

    /// 重新开始当前关卡。
    private func restart() {
        manager.start(level: level, seed: seed)
        scene = GameScene(size: CGSize(width: 390, height: 720), manager: manager)
    }

    /// 继续到下一关，日常挑战和禅模式回到当前局重开。
    private func continueNext() {
        guard level.mode == .classic || level.mode == .timeRush else {
            restart()
            return
        }
        level = LevelManager.shared.config(for: min(60, level.id + 1))
        manager.start(level: level)
        scene = GameScene(size: CGSize(width: 390, height: 720), manager: manager)
    }
}

/// 显示紧凑 HUD 指标，减少对麻将牌面的遮挡。
private struct CompactStat: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 2) {
            Text(title).font(.caption2.weight(.bold)).foregroundStyle(.mint)
            Text(value)
                .font(.subheadline.weight(.heavy))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .background(.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.mint.opacity(0.28), lineWidth: 1))
    }
}

/// 显示游戏页音乐开关按钮。
private struct MusicToggleButton: View {
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isOn ? "speaker.wave.2.fill" : "speaker.slash.fill")
                .font(.subheadline.weight(.heavy))
                .foregroundStyle(isOn ? .mint : .white.opacity(0.72))
                .frame(width: 38, height: 38)
                .background(.black.opacity(0.3), in: Circle())
                .overlay(Circle().stroke(.mint.opacity(isOn ? 0.5 : 0.24), lineWidth: 1))
        }
        .accessibilityLabel(isOn ? "Music On" : "Music Off")
    }
}

/// 显示道具按钮和金币价格。
private struct PowerUpButton: View {
    let title: String
    let cost: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(title).font(.caption2.weight(.heavy)).multilineTextAlignment(.center)
                Text("\(cost)c").font(.caption2)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(.mint.opacity(0.16), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.mint.opacity(0.45), lineWidth: 1))
        }
    }
}

/// 为数组提供安全下标，避免 UI 读取越界。
private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
