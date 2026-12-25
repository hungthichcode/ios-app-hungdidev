import SwiftUI

@main
struct MyApp: App {
    @StateObject private var store = Store()
    @Environment(\.scenePhase) private var phase
    @AppStorage("theme") private var theme = Theme.system

    var body: some Scene {
        WindowGroup {
            TabView {
                StickerView()
                    .tabItem { Label("Sticker", systemImage: "face.smiling") }
                RingtoneView()
                    .tabItem { Label("Chuông", systemImage: "bell") }
                HistoryView()
                    .tabItem { Label("Clipboard", systemImage: "doc.on.clipboard") }
                ThemeView()
                    .tabItem { Label("Giao diện", systemImage: "paintpalette") }
            }
            .tint(theme.accent)
            .preferredColorScheme(theme.scheme)
            .environmentObject(store)
            .onAppear { store.capture() }
            .onChange(of: phase) { newPhase in
                if newPhase == .active { store.capture() }
            }
        }
    }
}
