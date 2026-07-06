import SwiftUI

/// 每日挑战页面，使用日期固定种子生成当天牌局。
struct DailyChallengeView: View {
    @EnvironmentObject private var saveManager: SaveManager
    private let level = LevelManager.shared.dailyConfig()
    private let seed = LevelManager.shared.dailySeed()

    var body: some View {
        ZStack {
            NeonBackground()
            VStack(spacing: 18) {
                Spacer()
                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 62))
                    .foregroundStyle(.mint)
                Text("Daily Challenge")
                    .font(.largeTitle.weight(.black))
                    .foregroundStyle(.white)
                Text("A fixed ring puzzle for today. Try to beat your best score!")
           
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.76))
                    .multilineTextAlignment(.center)
                VStack(spacing: 8) {
                    Text(level.goalText)
                    Text("Best Today \(todayBest)")
                    Text("Time \(level.timeLimit)s · Moves \(level.moves)")
                }
                .font(.headline.weight(.bold))
                .foregroundStyle(.mint)
                .padding()
                .frame(maxWidth: .infinity)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 20))

                NavigationLink(destination: GameView(level: level, seed: seed)) {
                    MenuButtonLabel(title: "Start Challenge", systemImage: "bolt.fill")
                }
                Spacer()
            }
            .padding(24)
        }
        .navigationTitle("Daily Challenge")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarDarkSchemeCompatible()
    }

    private var todayBest: Int {
        saveManager.dailyBestScores[SaveManager.dailyKey(for: Date())] ?? 0
    }
}
