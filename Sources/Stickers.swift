import SwiftUI
import PhotosUI
import Photos
import Vision
import CoreImage

let ciContext = CIContext()

// Xoá nền, giữ độ phân giải gốc
func removeBackground(_ image: UIImage) -> CIImage? {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let size = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
    let upright = UIGraphicsImageRenderer(size: size, format: format).image { _ in
        image.draw(in: CGRect(origin: .zero, size: size))
    }
    guard let cg = upright.cgImage else { return nil }
    let handler = VNImageRequestHandler(cgImage: cg)
    let request = VNGenerateForegroundInstanceMaskRequest()
    guard (try? handler.perform([request])) != nil,
          let result = request.results?.first,
          let buffer = try? result.generateMaskedImage(ofInstances: result.allInstances,
              from: handler, croppedToInstancesExtent: true)
    else { return nil }
    return CIImage(cvPixelBuffer: buffer)
}

func makeSticker(_ subject: CIImage, width: Double, color: UIColor) -> Data? {
    var result = subject
    if width > 0 {
        let radius = width / 1000 * max(subject.extent.width, subject.extent.height)
        let mask = subject.applyingFilter("CIMorphologyMaximum", parameters: ["inputRadius": radius])
        let border = CIImage(color: CIColor(color: color))
            .cropped(to: mask.extent)
            .applyingFilter("CIBlendWithAlphaMask", parameters: [
                "inputBackgroundImage": CIImage.empty(),
                "inputMaskImage": mask
            ])
        result = subject.composited(over: border)
    }
    guard let cg = ciContext.createCGImage(result, from: result.extent) else { return nil }
    return UIImage(cgImage: cg).pngData()
}

struct StickerView: View {
    @State private var item: PhotosPickerItem?
    @State private var subject: CIImage?
    @State private var png: Data?
    @State private var file: URL?
    @State private var width = 10.0
    @State private var color = Color.white
    @State private var message = ""

    var body: some View {
        NavigationStack {
            Form {
                Section { Text("Chọn ảnh để xoá nền, thêm viền, rồi chia sẻ hoặc lưu.").font(.footnote).foregroundColor(.secondary) }
                PhotosPicker("Chọn ảnh", selection: $item, matching: .images)
                if let png, let image = UIImage(data: png) {
                    Image(uiImage: image).resizable().scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: 280)
                }
                if subject != nil {
                    Section("Viền") {
                        Slider(value: $width, in: 0...30) { editing in
                            if !editing { render() }
                        }
                        ColorPicker("Màu viền", selection: $color, supportsOpacity: false)
                    }
                    Section {
                        if let file { ShareLink("Chia sẻ (Messenger...)", item: file) }
                        Button("Copy sticker") {
                            if let png {
                                UIPasteboard.general.setData(png, forPasteboardType: "public.png")
                                message = "Đã copy"
                            }
                        }
                        Button("Lưu vào Ảnh") { saveToPhotos() }
                    }
                }
                Text(message)
            }
            .themed()
            .navigationTitle("Sticker")
            .onChange(of: item) { picked in load(picked) }
            .onChange(of: color) { _ in render() }
        }
    }

    func load(_ picked: PhotosPickerItem?) {
        guard let picked else { return }
        message = "Đang xoá nền..."
        Task { @MainActor in
            guard let data = try? await picked.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                message = "Không đọc được ảnh"
                return
            }
            let cut = await Task.detached { removeBackground(image) }.value
            subject = cut
            png = nil
            message = cut == nil ? "Không tách được chủ thể" : ""
            render()
        }
    }

    func render() {
        guard let subject else { return }
        let size = width
        let tint = UIColor(color)
        Task { @MainActor in
            let data = await Task.detached { makeSticker(subject, width: size, color: tint) }.value
            png = data
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("sticker.png")
            try? data?.write(to: url)
            file = data == nil ? nil : url
        }
    }

    func saveToPhotos() {
        guard let png else { return }
        PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .photo, data: png, options: nil)
        } completionHandler: { ok, _ in
            DispatchQueue.main.async { message = ok ? "Đã lưu" : "Không lưu được" }
        }
    }
}
