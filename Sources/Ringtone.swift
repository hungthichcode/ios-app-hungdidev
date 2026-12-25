import SwiftUI
import AVFoundation
import UniformTypeIdentifiers

// Cắt tối đa 29.9 giây và tăng độ to
func boost(_ source: URL, start: Double, gain: Double) throws -> URL {
    let input = try AVAudioFile(forReading: source)
    let format = input.processingFormat
    let rate = format.sampleRate
    let first = AVAudioFramePosition(start * rate)
    guard first < input.length else { throw CocoaError(.fileReadCorruptFile) }
    input.framePosition = first
    let count = AVAudioFrameCount(min(Double(input.length - first), 29.9 * rate))
    guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count) else {
        throw CocoaError(.fileReadCorruptFile)
    }
    try input.read(into: buffer, frameCount: count)
    guard let data = buffer.floatChannelData else { throw CocoaError(.fileReadCorruptFile) }
    let channels = Int(format.channelCount)
    let frames = Int(buffer.frameLength)

    var peak: Float = 0.001
    for c in 0..<channels {
        for i in 0..<frames { peak = max(peak, abs(data[c][i])) }
    }
    // Chuẩn hoá rồi nén mềm để to hơn mà ít rè
    let g = Float(gain)
    for c in 0..<channels {
        for i in 0..<frames { data[c][i] = 0.95 * tanh(g * data[c][i] / peak) / tanh(g) }
    }

    let url = FileManager.default.temporaryDirectory.appendingPathComponent("NhacChuong.m4a")
    try? FileManager.default.removeItem(at: url)
    let output = try AVAudioFile(forWriting: url, settings: [
        AVFormatIDKey: kAudioFormatMPEG4AAC,
        AVSampleRateKey: rate,
        AVNumberOfChannelsKey: channels
    ], commonFormat: .pcmFormatFloat32, interleaved: false)
    try output.write(from: buffer)
    return url
}

struct RingtoneView: View {
    @State private var picking = false
    @State private var source: URL?
    @State private var result: URL?
    @State private var start = 0.0
    @State private var gain = 3.0
    @State private var player: AVAudioPlayer?
    @State private var message = ""

    var body: some View {
        NavigationStack {
            Form {
                Button("Chọn file nhạc") { picking = true }
                if let source {
                    Text(source.lastPathComponent)
                    Stepper("Bắt đầu từ giây \(Int(start))", value: $start, in: 0...600, step: 5)
                    Text("Độ boost: \(Int(gain))")
                    Slider(value: $gain, in: 1...8, step: 1)
                    Button("Tạo và nghe thử") { create(source) }
                }
                if let result {
                    Button("Dừng phát") { player?.stop() }
                    ShareLink("Đặt làm nhạc chuông", item: result)
                }
                Text(message)
            }
            .navigationTitle("Nhạc chuông")
            .sheet(isPresented: $picking) {
                AudioPicker { url in open(url) }
            }
        }
    }

    func open(_ url: URL) {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let copy = FileManager.default.temporaryDirectory
            .appendingPathComponent("goc-" + url.lastPathComponent)
        do {
            try? FileManager.default.removeItem(at: copy)
            try FileManager.default.copyItem(at: url, to: copy)
            source = copy
            result = nil
            start = 0
            message = ""
        } catch {
            message = "Không mở được file: \(error.localizedDescription)"
        }
    }

    func create(_ url: URL) {
        player?.stop()
        do {
            let file = try boost(url, start: start, gain: gain)
            result = file
            try AVAudioSession.sharedInstance().setCategory(.playback)
            player = try AVAudioPlayer(contentsOf: file)
            player?.play()
            message = ""
        } catch {
            message = "Lỗi: \(error.localizedDescription)"
        }
    }
}

// asCopy: iOS tự chép file vào app trước khi trả về
struct AudioPicker: UIViewControllerRepresentable {
    let onPick: (URL) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.audio], asCopy: true)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: (URL) -> Void
        init(onPick: @escaping (URL) -> Void) { self.onPick = onPick }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            if let url = urls.first { onPick(url) }
        }
    }
}
