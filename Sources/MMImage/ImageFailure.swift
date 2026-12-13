import Foundation

/// Why encoded image data could not be used.
public enum ImageFailure: Error, Sendable, Equatable, CustomStringConvertible {
    /// The bytes are not a JPEG or PNG image.
    case notAnImage
    /// The bytes start like an image but the image is incomplete.
    case truncated
    /// The image could not be encoded.
    case encodingFailed

    public var description: String {
        switch self {
        case .notAnImage:
            return "not an image"
        case .truncated:
            return "truncated image"
        case .encodingFailed:
            return "image encoding failed"
        }
    }
}

/// A supported encoded image and the facts known about it.
public struct ImageData: Sendable, Equatable {
    public var data: Data
    public var type: ImageType
    public var pixelSize: PixelSize

    public init(data: Data, type: ImageType, pixelSize: PixelSize) {
        self.data = data
        self.type = type
        self.pixelSize = pixelSize
    }
}

/// Encoded image formats supported by this package.
public enum ImageType: String, Sendable, Equatable {
    case jpeg
    case png
}
