import SwiftUI
import UIKit

struct Clip: Codable, Identifiable {
    var id = UUID()
    var text: String
    var date: Date?
}

final class Store: ObservableObject {
    @Published var clips: [Clip] = [] {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(clips), forKey: "clips") }
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: "clips"),
           let saved = try? JSONDecoder().decode([Clip].self, from: data) {
            clips = saved.map { Clip(id: $0.id, text: $0.text, date: $0.date ?? Date()) }
        }
    }

    // Tự xoá mục cũ hơn 10 ngày
    func prune() {
        let limit = Date().addingTimeInterval(-10 * 86400)
        clips.removeAll { ($0.date ?? Date()) < limit }
    }

    func add(_ text: String) {
        guard !text.isEmpty else { return }
        clips.removeAll { $0.text == text }
        clips.insert(Clip(text: text, date: Date()), at: 0)
    }

    func capture() {
        prune()
        let board = UIPasteboard.general
        guard board.changeCount != UserDefaults.standard.integer(forKey: "change") else { return }
        remember()
        if board.hasStrings, let text = board.string { add(text) }
    }

    func copy(_ text: String) {
        UIPasteboard.general.string = text
        remember()
    }

    func remember() {
        UserDefaults.standard.set(UIPasteboard.general.changeCount, forKey: "change")
    }
}

struct HistoryView: View {
    @EnvironmentObject var store: Store
    @State private var days = 10
    @State private var confirm = false

    var shown: [Clip] {
        let limit = Date().addingTimeInterval(-Double(days) * 86400)
        return store.clips.filter { ($0.date ?? Date()) >= limit }
    }

    var body: some View {
        NavigationStack {
            List {
                Stepper("Xem trong \(days) ngày", value: $days, in: 1...10)
                PasteButton(payloadType: String.self) { items in
                    DispatchQueue.main.async { items.forEach { store.add($0) } }
                }
                ForEach(shown) { clip in
                    Button { store.copy(clip.text) } label: {
                        VStack(alignment: .leading) {
                            Text(clip.text).lineLimit(3).foregroundColor(.primary)
                            Text(clip.date ?? Date(), style: .date)
                                .font(.caption).foregroundColor(.secondary)
                        }
                    }
                    .swipeActions {
                        Button("Xoá", role: .destructive) {
                            store.clips.removeAll { $0.id == clip.id }
                        }
                    }
                }
            }
            .themed()
            .navigationTitle("Lịch sử")
            .toolbar {
                Button("Xoá tất cả", role: .destructive) { confirm = true }
            }
            .confirmationDialog("Xoá toàn bộ lịch sử?", isPresented: $confirm) {
                Button("Xoá tất cả", role: .destructive) {
                    store.clips = []
                    UIPasteboard.general.items = []
                    store.remember()
                }
            }
        }
    }
}
