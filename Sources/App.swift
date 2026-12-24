import SwiftUI

@main
struct MyApp: App {
    @StateObject private var store = Store()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            TabView {
                StickerView()
                    .tabItem { Label("Sticker", systemImage: "face.smiling") }
                RingtoneView()
                    .tabItem { Label("Chuông", systemImage: "bell") }
                HistoryView()
                    .tabItem { Label("Clipboard", systemImage: "doc.on.clipboard") }
            }
            .environmentObject(store)
            .onAppear { store.capture() }
            .onChange(of: phase) { newPhase in
                if newPhase == .active { store.capture() }
            }
        }
    }
}
