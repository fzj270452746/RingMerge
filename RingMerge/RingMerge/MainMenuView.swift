import SwiftUI

/// 主菜单页面，展示游戏标题和核心入口。
struct MainMenuView: View {
    @EnvironmentObject private var saveManager: SaveManager

    var body: some View {
        ZStack {
            NeonBackground()
            VStack(spacing: 18) {
                Spacer()
                VStack(spacing: 8) {
                    Text("Mahjong")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                    Text("Ring Merge")
                        .font(.system(size: 44, weight: .black, design: .rounded))
                    Text("Neon jade puzzle rings")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.mint)
                }
                .foregroundStyle(.white)

                VStack(spacing: 12) {
                    NavigationLink(destination: LevelSelectView()) {
                        MenuButtonLabel(title: "Play", systemImage: "play.fill")
                    }
                    NavigationLink(destination: DailyChallengeView()) {
                        MenuButtonLabel(title: "Daily Challenge", systemImage: "calendar")
                    }
                    NavigationLink(destination: AchievementsView()) {
                        MenuButtonLabel(title: "Achievements", systemImage: "trophy.fill")
                    }
                    NavigationLink(destination: HowToPlayView()) {
                        MenuButtonLabel(title: "How to Play", systemImage: "questionmark.circle.fill")
                    }
                    NavigationLink(destination: SettingsView()) {
                        MenuButtonLabel(title: "Settings", systemImage: "gearshape.fill")
                    }
                }
                .padding(.horizontal, 28)

                HStack(spacing: 16) {
                    Text("Best Score \(saveManager.highScore)")
                    Text("Coins \(saveManager.coins)")
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(.white.opacity(0.72))
                Spacer()
            }
            .padding(.vertical, 24)
        }
        .navigationBarHidden(true)
    }
}

/// 统一菜单按钮样式。
struct MenuButtonLabel: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack {
            Image(systemName: systemImage)
            Text(title)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.heavy))
        }
        .font(.headline.weight(.heavy))
        .foregroundStyle(.white)
        .padding()
        .frame(maxWidth: .infinity)
        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(.mint.opacity(0.55), lineWidth: 1))
        .shadow(color: .mint.opacity(0.25), radius: 12)
    }
}

/// 统一霓虹翡翠背景。
struct NeonBackground: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color(red: 0.015, green: 0.025, blue: 0.05),
                Color(red: 0.02, green: 0.12, blue: 0.11),
                Color(red: 0.04, green: 0.02, blue: 0.08)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
        .overlay {
            ZStack {
                Circle().stroke(.mint.opacity(0.18), lineWidth: 2).frame(width: 290, height: 290).blur(radius: 1)
                Circle().stroke(.cyan.opacity(0.12), lineWidth: 8).frame(width: 420, height: 420).blur(radius: 12)
            }
            .offset(y: -80)
        }
    }
}
