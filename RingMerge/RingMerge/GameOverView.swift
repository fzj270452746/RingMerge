import SwiftUI

/// 游戏结算覆盖层，展示胜负、分数、最佳分和后续操作。
struct GameOverView: View {
    @ObservedObject var manager: GameManager
    let onRetry: () -> Void
    let onContinue: () -> Void
    let onMenu: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea()
            VStack(spacing: 16) {
                Text(manager.endState == .completed ? "Level Complete" : "Challenge Failed")
                    .font(.largeTitle.weight(.black))
                    .foregroundStyle(manager.endState == .completed ? .mint : .red)
                VStack(spacing: 8) {
                    resultRow("Final Score", "\(manager.scoreManager.score)")
                    resultRow("Best Score", "\(SaveManager.shared.highScore)")
                    resultRow("Best Combo", "x\(manager.scoreManager.bestCombo)")
                    resultRow("Triple Matches", "\(manager.scoreManager.tripleMatches)")
                    resultRow("Sequence Matches", "\(manager.scoreManager.sequenceMatches)")
                }
                .padding()
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(.mint.opacity(0.35), lineWidth: 1))

                Button(action: onContinue) {
                    MenuButtonLabel(title: manager.endState == .completed ? "Continue" : "Retry", systemImage: manager.endState == .completed ? "arrow.right.circle.fill" : "arrow.clockwise")
                }
                Button(action: onRetry) {
                    MenuButtonLabel(title: "Retry", systemImage: "gobackward")
                }
                Button(action: onMenu) {
                    Text("Back to Menu")
                        .font(.headline.weight(.heavy))
                        .foregroundStyle(.white)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
                }
            }
            .padding(24)
        }
    }

    /// 创建结算数据行。
    private func resultRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).fontWeight(.black)
        }
        .font(.headline)
        .foregroundStyle(.white)
    }
}
