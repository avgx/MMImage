import CoreGraphics
import Foundation

/// The size of an image in pixels.
public struct PixelSize: Hashable, Sendable, Codable, CustomStringConvertible {
    public var width: Int
    public var height: Int

    public init(width: Int, height: Int) {
        self.width = width
        self.height = height
    }

    public var description: String { "\(width)×\(height)" }

    /// The size scaled to `height`, keeping the aspect. Never scales up.
    public func scaled(toHeight target: Int) -> PixelSize {
        guard target > 0, height > target, height > 0 else { return self }
        let width = Int((Double(self.width) * Double(target) / Double(height)).rounded())
        return PixelSize(width: max(width, 1), height: target)
    }

    public init(image: CGImage) {
        self.init(width: image.width, height: image.height)
    }
}
