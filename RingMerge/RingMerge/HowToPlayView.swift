import SwiftUI

/// 新手教程和规则说明页面。
struct HowToPlayView: View {
    @EnvironmentObject private var saveManager: SaveManager

    private let lessons = [
        "Pick one tile from each ring.",
        "Match three identical values for a Triple Match.",
        "Match three consecutive values for a Sequence.",
        "Keep your combo alive for bonus points.",
        "Special tiles can change the flow of the game.",
        "Wild Tile can stand in for a missing value.",
        "Freeze, Bomb, Double, and Shuffle tiles add tactical moments."
    ]

    var body: some View {
        ZStack {
            NeonBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("How to Play")
                        .font(.largeTitle.weight(.black))
                        .foregroundStyle(.white)
                    ForEach(Array(lessons.enumerated()), id: \.offset) { index, lesson in
                        HStack(alignment: .top, spacing: 14) {
                            Text("\(index + 1)")
                                .font(.headline.weight(.black))
                                .foregroundStyle(.black)
                                .frame(width: 32, height: 32)
                                .background(.mint, in: Circle())
                            Text(lesson)
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(.white)
                        }
                        .padding()
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
                    }

                    NavigationLink(destination: GameView(level: tutorialLevel)) {
                        MenuButtonLabel(title: "Start Tutorial", systemImage: "sparkles")
                    }
                    Button("Mark Tutorial Complete") {
                        saveManager.markTutorialSeen()
                    }
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.mint)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                }
                .padding()
            }
        }
        .navigationTitle("How to Play")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarDarkSchemeCompatible()
    }

    private var tutorialLevel: LevelConfig {
        LevelConfig(id: 1, mode: .zen, targetScore: 600, targetTriples: 0, targetCombo: 0, moves: 999, timeLimit: 999, tileCount: 8, speedMultiplier: 0.75, specialChance: 0.04)
    }
}
