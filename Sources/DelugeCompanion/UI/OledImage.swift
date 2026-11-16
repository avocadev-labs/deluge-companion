import CoreGraphics
import Foundation

/// Wraps visible OLED pixels in a grayscale `CGImage`.
enum OledImage {
    /// - Parameter pixels: `OledPixels.visible` output, one byte per pixel.
    /// - Returns: a 128 × 43 image, or nil if CoreGraphics rejects the buffer.
    static func make(_ pixels: [UInt8]) -> CGImage? {
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: Config.oledWidth,
            height: Config.oledVisibleRows,
            bitsPerComponent: 8,
            bitsPerPixel: 8,
            bytesPerRow: Config.oledWidth,
            space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }
}
