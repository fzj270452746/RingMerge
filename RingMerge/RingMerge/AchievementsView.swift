import SwiftUI

/// 成就页面，展示本地已解锁和未解锁成就。
struct AchievementsView: View {
    @EnvironmentObject private var saveManager: SaveManager
    private let achievementManager = AchievementManager.shared

    var body: some View {
        ZStack {
            NeonBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Achievements")
                        .font(.largeTitle.weight(.black))
                        .foregroundStyle(.white)
                    ForEach(achievementManager.achievements) { achievement in
                        achievementRow(achievement)
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Achievements")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarDarkSchemeCompatible()
    }

    /// 创建单条成就展示行。
    private func achievementRow(_ achievement: Achievement) -> some View {
        let unlocked = saveManager.achievements.contains(achievement.id)
        return HStack(spacing: 14) {
            Image(systemName: unlocked ? "trophy.fill" : "lock.fill")
                .font(.title2)
                .foregroundStyle(unlocked ? .yellow : .gray)
                .frame(width: 38)
            VStack(alignment: .leading, spacing: 4) {
                Text(achievement.title)
                    .font(.headline.weight(.heavy))
                Text(achievement.description)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.68))
            }
            Spacer()
        }
        .foregroundStyle(.white)
        .padding()
        .background(.white.opacity(unlocked ? 0.12 : 0.06), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke((unlocked ? Color.yellow : Color.mint).opacity(0.35), lineWidth: 1))
    }
}
