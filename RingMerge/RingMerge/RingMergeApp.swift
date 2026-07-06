import SwiftUI

struct RingMergeRootView: View {
    var body: some View {
        ContentView()
            .environmentObject(SaveManager.shared)
    }
}
