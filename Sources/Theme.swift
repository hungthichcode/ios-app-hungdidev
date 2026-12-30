import SwiftUI

enum Theme: String, CaseIterable, Identifiable {
    case system, neon, sunset, ocean, sakura, matrix
    var id: String { rawValue }

    var name: String {
        switch self {
        case .system: return "Mặc định"
        case .neon: return "Neon đêm"
        case .sunset: return "Hoàng hôn"
        case .ocean: return "Đại dương"
        case .sakura: return "Hoa anh đào"
        case .matrix: return "Ma trận"
        }
    }

    var accent: Color {
        switch self {
        case .system: return .blue
        case .neon: return .pink
        case .sunset: return .orange
        case .ocean: return .cyan
        case .sakura: return Color(red: 0.8, green: 0.2, blue: 0.45)
        case .matrix: return .green
        }
    }

    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .sakura: return .light
        default: return .dark
        }
    }

    var colors: [Color] {
        switch self {
        case .system: return [Color(.systemGroupedBackground), Color(.systemGroupedBackground)]
        case .neon: return [Color(red: 0.15, green: 0, blue: 0.3), .black]
        case .sunset: return [Color(red: 0.5, green: 0.15, blue: 0.25), Color(red: 0.15, green: 0.05, blue: 0.2)]
        case .ocean: return [Color(red: 0, green: 0.25, blue: 0.4), Color(red: 0, green: 0.05, blue: 0.15)]
        case .sakura: return [Color(red: 1, green: 0.85, blue: 0.9), Color(red: 1, green: 0.96, blue: 0.97)]
        case .matrix: return [.black, Color(red: 0, green: 0.15, blue: 0.05)]
        }
    }

    var background: LinearGradient {
        LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
    }
}

struct Themed: ViewModifier {
    @AppStorage("theme") private var theme = Theme.system

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(theme.background.ignoresSafeArea())
    }
}

extension View {
    func themed() -> some View { modifier(Themed()) }
}

struct ThemeView: View {
    @AppStorage("theme") private var theme = Theme.system

    var body: some View {
        NavigationStack {
            List {
                Section { Text("Chọn giao diện cho app và xem thông tin nhà phát triển.")
                    .font(.footnote).foregroundColor(.secondary) }
                Section("Giao diện") {
                    ForEach(Theme.allCases) { item in
                        Button { theme = item } label: {
                            HStack {
                                Circle().fill(item.accent).frame(width: 28, height: 28)
                                Text(item.name).foregroundColor(.primary)
                                Spacer()
                                if item == theme { Image(systemName: "checkmark") }
                            }
                        }
                    }
                }
                Section("About Dev") {
                    LabeledContent("Nhà phát triển", value: "HungDev")
                    LabeledContent("Bundle ID", value: Bundle.main.bundleIdentifier ?? "")
                    LabeledContent("Phiên bản", value: "1.0")
                    LabeledContent("iOS", value: UIDevice.current.systemVersion)
                }
            }
            .themed()
            .navigationTitle("Cài đặt")
        }
    }
}
