import SwiftUI

@main
struct MyApp: App {
    @StateObject private var store = Store()
    @Environment(\.scenePhase) private var phase
    @AppStorage("theme") private var theme = Theme.system

    @AppStorage("checkedOS") private var checkedOS = false
    @State private var showCheck = false

    var support: String {
        let extra: String
        if #available(iOS 26, *) {
            extra = "Hỗ trợ đầy đủ tính năng."
        } else {
            extra = "Đặt nhạc chuông trực tiếp cần iOS 26 trở lên."
        }
        return "iOS \(UIDevice.current.systemVersion). " + extra
    }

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
                    .tabItem { Label("Cài đặt", systemImage: "gearshape") }
            }
            .tint(theme.accent)
            .preferredColorScheme(theme.scheme)
            .environmentObject(store)
            .onAppear {
                store.capture()
                if !checkedOS { showCheck = true }
            }
            .alert("Kiểm tra iOS", isPresented: $showCheck) {
                Button("OK") { checkedOS = true }
            } message: {
                Text(support)
            }
            .onChange(of: phase) { newPhase in
                if newPhase == .active { store.capture() }
            }
        }
    }
}
