import SwiftUI

/// 设置页面，管理本地音效和音乐开关。
struct SettingsView: View {
    @EnvironmentObject private var saveManager: SaveManager
    @State private var soundEnabled = true
    @State private var musicEnabled = true

    var body: some View {
        ZStack {
            NeonBackground()
            VStack(spacing: 18) {
                Text("Settings")
                    .font(.largeTitle.weight(.black))
                    .foregroundStyle(.white)
                Toggle("Sound Effects", isOn: $soundEnabled)
                    .toggleStyle(.switch)
                    .settingsRow()
                Toggle("Music", isOn: $musicEnabled)
                    .toggleStyle(.switch)
                    .settingsRow()
                Text("No in-app purchases, no gambling mechanics.")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.72))
                    .multilineTextAlignment(.center)
                    .padding()
                Spacer()
            }
            .padding()
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarDarkSchemeCompatible()
        .onAppear {
            soundEnabled = saveManager.soundEnabled
            musicEnabled = saveManager.musicEnabled
        }
        .onChange(of: soundEnabled) { _ in save() }
        .onChange(of: musicEnabled) { _ in save() }
    }

    /// 保存当前设置到本地。
    private func save() {
        saveManager.saveSettings(sound: soundEnabled, music: musicEnabled)
    }
}

/// 设置行样式扩展，保持设置页面统一视觉。
private extension View {
    func settingsRow() -> some View {
        self
            .font(.headline.weight(.bold))
            .foregroundStyle(.white)
            .padding()
            .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(.mint.opacity(0.45), lineWidth: 1))
    }
}
