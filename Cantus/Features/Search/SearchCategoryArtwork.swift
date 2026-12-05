import CoreImage
import CoreImage.CIFilterBuiltins
import CryptoKit
import SwiftUI
import UIKit
import Vision

// Apple Music 搜索页分类卡：抠人 → 去色 → 双色调 → 透明 PNG，磁盘缓存。
nonisolated struct DuotoneTint: Hashable, Sendable {
    let hex: UInt32

    var r: Double { Double((hex >> 16) & 0xFF) / 255 }
    var g: Double { Double((hex >> 8) & 0xFF) / 255 }
    var b: Double { Double(hex & 0xFF) / 255 }
    var color: Color { Color(red: r, green: g, blue: b) }

    /// t=0 原色，t=1 目标色
    func ciColor(mixing target: Double, _ t: Double) -> CIColor {
        CIColor(
            red: r + (target - r) * t,
            green: g + (target - g) * t,
            blue: b + (target - b) * t
        )
    }

    // 实测 Apple Music 底色（IMG_0206 卡片中心取样）
    static let palette: [DuotoneTint] = [
        .init(hex: 0xA8343F), .init(hex: 0xDAB63C), .init(hex: 0xE3658A), .init(hex: 0x6A8BE8),
        .init(hex: 0xD08939), .init(hex: 0x55BA7E), .init(hex: 0xDB6547), .init(hex: 0x8D75D7),
    ]
}

actor SearchCategoryArtworkRenderer {
    static let shared = SearchCategoryArtworkRenderer()

    /// 质量门槛：原图短边、主体高度占比
    private static let minimumSourcePixels: CGFloat = 800
    private static let minimumSubjectHeightRatio: CGFloat = 0.45
    private static let cacheVersion = 1
    private static let displayScale: CGFloat = 3

    private let context = CIContext(options: [.cacheIntermediates: false])
    private var memory: [String: UIImage] = [:]

    private lazy var directory: URL = {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SearchCategoryArtwork", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    func cached(key: String) -> UIImage? {
        if let image = memory[key] { return image }
        let url = fileURL(for: key)
        guard let data = try? Data(contentsOf: url),
              let image = UIImage(data: data, scale: Self.displayScale) else { return nil }
        memory[key] = image
        return image
    }

    /// 依次尝试候选图，第一张通过质量门槛的胜出。
    func render(key: String, tint: DuotoneTint, candidates: [URL]) async -> UIImage? {
        if let hit = cached(key: key) { return hit }
        for url in candidates {
            guard let data = try? await Self.download(url),
                  let cgImage = Self.duotoneCutout(data: data, tint: tint, context: context) else { continue }
            let image = UIImage(cgImage: cgImage, scale: Self.displayScale, orientation: .up)
            memory[key] = image
            if let png = image.pngData() { try? png.write(to: fileURL(for: key), options: .atomic) }
            return image
        }
        return nil
    }

    private func fileURL(for key: String) -> URL {
        let digest = SHA256.hash(data: Data("v\(Self.cacheVersion)-\(key)".utf8))
            .map { String(format: "%02x", $0) }.joined()
        return directory.appendingPathComponent("\(digest).png")
    }

    nonisolated private static func download(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url, cachePolicy: .returnCacheDataElseLoad, timeoutInterval: 20)
        request.setValue("image/jpeg,image/*;q=0.8", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode), !data.isEmpty else {
            throw URLError(.badServerResponse)
        }
        return data
    }

    nonisolated private static func duotoneCutout(data: Data, tint: DuotoneTint, context: CIContext) -> CGImage? {
        guard let input = CIImage(data: data, options: [.applyOrientationProperty: true]),
              min(input.extent.width, input.extent.height) >= minimumSourcePixels else { return nil }

        // 1. 抠人（iOS 17+ 前景实例分割，边缘带半透明过渡）
        let handler = VNImageRequestHandler(ciImage: input)
        let request = VNGenerateForegroundInstanceMaskRequest()
        guard (try? handler.perform([request])) != nil,
              let observation = request.results?.first,
              !observation.allInstances.isEmpty,
              let buffer = try? observation.generateMaskedImage(
                ofInstances: observation.allInstances,
                from: handler,
                croppedToInstancesExtent: true
              ) else { return nil }
        let cutout = CIImage(cvPixelBuffer: buffer)
        guard cutout.extent.height / input.extent.height >= minimumSubjectHeightRatio else { return nil }

        // 2. 去色 + 对比度 1.15，再 2 色映射（在非预乘 alpha 上做，避免发丝边缘发黑）
        let mono = CIFilter.colorControls()
        mono.inputImage = cutout.unpremultiplyingAlpha()
        mono.saturation = 0
        mono.contrast = 1.15

        let falseColor = CIFilter.falseColor()
        falseColor.inputImage = mono.outputImage
        falseColor.color0 = tint.ciColor(mixing: 0, 0.78)   // 暗部：底色压暗
        falseColor.color1 = tint.ciColor(mixing: 1, 0.45)   // 亮部：底色提亮

        guard let toned = falseColor.outputImage?.premultiplyingAlpha() else { return nil }
        return context.createCGImage(
            toned,
            from: cutout.extent,
            format: .RGBA8,
            colorSpace: CGColorSpace(name: CGColorSpace.sRGB)
        )
    }
}

/// 去掉网易云图片的 param / imageView，拿原图。
nonisolated func originalNeteaseImageURL(_ source: String?) -> URL? {
    guard let url = makeArtworkURL(from: source),
          var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
    components.query = nil
    return components.url
}
