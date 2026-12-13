import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// The image the caller wants to store or transfer.
public enum ImageInput: Sendable {
    /// Encoded image data, usually JPEG.
    case encoded(Data)
    /// A decoded image, for example from a video decoder. It is encoded as JPEG on store.
    case image(CGImage)
}

/// Validation, decoding, encoding and downscaling for still images.
///
/// The package has no network and no UI. It works on JPEG and PNG data.
public enum ImageCoding {
    // MARK: - Validation

    /// Checks that the data is a complete JPEG or PNG image.
    ///
    /// Image I/O can report a partial JPEG as some image, so the marker check is
    /// done before the ImageIO check. An HTML page or other data that is not a
    /// known image gives `notAnImage`; a known image without its end marker or a
    /// complete ImageIO status gives `truncated`.
    public static func inspect(_ data: Data) -> Result<ImageData, ImageFailure> {
        guard let type = ImageType(data) else { return .failure(.notAnImage) }
        guard type.hasEndMarker(data) else { return .failure(.truncated) }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetType(source) as String? == type.identifier,
              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete,
              let size = pixelSize(of: source) else {
            return .failure(.truncated)
        }
        return .success(ImageData(data: data, type: type, pixelSize: size))
    }

    // MARK: - Decoding

    /// Decodes full pixels or a thumbnail. A thumbnail never scales up.
    public static func decode(_ data: Data, maxPixelSize: Int? = nil) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        if let maxPixelSize, maxPixelSize > 0 {
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
            ]
            return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        }
        return CGImageSourceCreateImageAtIndex(
            source,
            0,
            [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        )
    }

    /// Decodes validated data, optionally at a smaller size.
    public static func decode(_ image: ImageData, maxPixelSize: Int? = nil) -> CGImage? {
        decode(image.data, maxPixelSize: maxPixelSize)
    }

    /// The pixel size recorded in the image properties.
    public static func pixelSize(of data: Data) -> PixelSize? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return pixelSize(of: source)
    }

    /// The pixel size recorded in the image properties, without decoding pixels.
    public static func pixelSize(of url: URL) -> PixelSize? {
        let options = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, options) else { return nil }
        return pixelSize(of: source)
    }

    // MARK: - Encoding

    /// Encodes an image as JPEG. Quality is clamped to 0...1.
    public static func encodeJPEG(_ image: CGImage, quality: Double = 0.85) -> Data? {
        encode(image, type: .jpeg, quality: quality)
    }

    /// Encodes an image as PNG.
    public static func encodePNG(_ image: CGImage) -> Data? {
        encode(image, type: .png, quality: nil)
    }

    /// Resizes an image to an exact pixel size, keeping its content.
    public static func resize(_ image: CGImage, to size: PixelSize) -> CGImage? {
        guard size.width > 0, size.height > 0 else { return nil }
        if size == PixelSize(image: image) { return image }
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: size.width,
            height: size.height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: size.width, height: size.height))
        return context.makeImage()
    }

    // MARK: - Storage preparation

    /// Turns the input into JPEG data at `height`, keeping the aspect and never
    /// scaling up. Encoded input that needs no downscale is stored as given.
    /// Encoded input that needs a downscale is decoded at the target size, not
    /// at full size first.
    @concurrent
    public static func prepare(
        _ input: ImageInput,
        height: Int?,
        quality: Double,
        requireJPEG: Bool = false
    ) async throws -> (data: Data, size: PixelSize) {
        try prepareNow(input, height: height, quality: quality, requireJPEG: requireJPEG)
    }

    /// Synchronous variant of ``prepare(_:height:quality:requireJPEG:)``.
    public static func prepareNow(
        _ input: ImageInput,
        height: Int?,
        quality: Double,
        requireJPEG: Bool = false
    ) throws -> (data: Data, size: PixelSize) {
        switch input {
        case .encoded(let data):
            guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                  let size = pixelSize(of: source)
            else { throw ImageFailure.truncated }
            let target = height.map { size.scaled(toHeight: $0) } ?? size
            let isJPEG = CGImageSourceGetType(source) as String? == ImageType.jpeg.identifier
            if target == size, !requireJPEG || isJPEG {
                return (data, size)
            }
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: max(target.width, target.height),
            ]
            guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
                  let encoded = encodeJPEG(image, quality: quality)
            else { throw ImageFailure.encodingFailed }
            return (encoded, PixelSize(image: image))

        case .image(let image):
            let size = PixelSize(image: image)
            let target = height.map { size.scaled(toHeight: $0) } ?? size
            let output = target == size ? image : try resizeOrThrow(image, to: target)
            guard let encoded = encodeJPEG(output, quality: quality) else {
                throw ImageFailure.encodingFailed
            }
            return (encoded, PixelSize(image: output))
        }
    }

    // MARK: - Internals

    public static func pixelSize(of source: CGImageSource) -> PixelSize? {
        guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int
        else { return nil }
        return PixelSize(width: width, height: height)
    }

    private static func encode(_ image: CGImage, type: ImageType, quality: Double?) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data,
            type.identifier as CFString,
            1,
            nil
        ) else { return nil }
        let options: CFDictionary?
        if let quality {
            let clamped = quality.isFinite ? min(max(quality, 0), 1) : 0.85
            options = [kCGImageDestinationLossyCompressionQuality: clamped] as CFDictionary
        } else {
            options = nil
        }
        CGImageDestinationAddImage(destination, image, options)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    private static func resizeOrThrow(_ image: CGImage, to size: PixelSize) throws -> CGImage {
        guard let output = resize(image, to: size) else { throw ImageFailure.encodingFailed }
        return output
    }
}

private extension ImageType {
    var identifier: String {
        switch self {
        case .jpeg:
            return UTType.jpeg.identifier
        case .png:
            return UTType.png.identifier
        }
    }

    init?(_ data: Data) {
        if data.starts(with: [0xFF, 0xD8, 0xFF]) {
            self = .jpeg
        } else if data.starts(with: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) {
            self = .png
        } else {
            return nil
        }
    }

    func hasEndMarker(_ data: Data) -> Bool {
        switch self {
        case .jpeg:
            return data.suffix(2).elementsEqual([0xFF, 0xD9])
        case .png:
            let end: [UInt8] = [0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82]
            return data.suffix(8).elementsEqual(end)
        }
    }
}
