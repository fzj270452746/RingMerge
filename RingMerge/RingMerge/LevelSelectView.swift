import SwiftUI

/// 关卡选择页面，展示 60 个逐步解锁的关卡。
struct LevelSelectView: View {
    @EnvironmentObject private var saveManager: SaveManager
    private let columns = [GridItem(.adaptive(minimum: 76), spacing: 12)]

    var body: some View {
        ZStack {
            NeonBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Select Level")
                        .font(.largeTitle.weight(.black))
                        .foregroundStyle(.white)
                    Text("Clear goals, earn coins, and unlock harder rotating rings.")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.mint)

                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(LevelManager.shared.levels) { level in
                            if level.id <= saveManager.unlockedLevel {
                                NavigationLink(destination: GameView(level: level)) {
                                    levelCard(level, locked: false)
                                }
                            } else {
                                levelCard(level, locked: true)
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Play")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarDarkSchemeCompatible()
    }

    /// 创建单个关卡卡片。
    private func levelCard(_ level: LevelConfig, locked: Bool) -> some View {
        VStack(spacing: 6) {
            Image(systemName: locked ? "lock.fill" : "circle.hexagongrid.fill")
                .foregroundStyle(locked ? .gray : .mint)
            Text("\(level.id)")
                .font(.headline.weight(.black))
            Text(level.mode == .timeRush ? "Rush" : "Classic")
                .font(.caption2.weight(.bold))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, minHeight: 76)
        .background(.white.opacity(locked ? 0.05 : 0.12), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke((locked ? Color.gray : Color.mint).opacity(0.45), lineWidth: 1))
    }
}
