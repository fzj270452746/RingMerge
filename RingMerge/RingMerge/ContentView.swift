import SwiftUI

/// 根视图，提供应用统一导航入口。
struct ContentView: View {
    var body: some View {
        NavigationView {
            MainMenuView()
        }
        .navigationViewStyle(.stack)
    }
}

extension View {
    @ViewBuilder
    func navigationBarDarkSchemeCompatible() -> some View {
        if #available(iOS 16.0, *) {
            self.toolbarColorScheme(.dark, for: .navigationBar)
        } else {
            self
        }
    }
}
