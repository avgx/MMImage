import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Reads and writes XMP string fields in JPEG files.
///
/// The metadata is merged into the existing JPEG without recompressing the
/// image. The namespace is an XML namespace URI; a URN is enough, it does not
/// have to be a reachable URL.
public enum JPEGMetadata {
    /// Merges the values into the JPEG and returns new image data.
    public static func embedding(
        _ values: [String: String],
        namespace: String,
        prefix: String,
        in data: Data
    ) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetType(source) as String? == UTType.jpeg.identifier else {
            return nil
        }
        let metadata = CGImageMetadataCreateMutable()
        guard CGImageMetadataRegisterNamespaceForPrefix(metadata, namespace as CFString, prefix as CFString, nil) else {
            return nil
        }
        for (key, value) in values {
            guard CGImageMetadataSetValueWithPath(metadata, nil, "\(prefix):\(key)" as CFString, value as CFString) else {
                return nil
            }
        }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            output,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        ) else { return nil }
        let options = [
            kCGImageDestinationMergeMetadata: true,
            kCGImageDestinationMetadata: metadata,
        ] as CFDictionary
        guard CGImageDestinationCopyImageSource(destination, source, options, nil) else {
            return nil
        }
        return output as Data
    }

    /// Reads the named fields from JPEG data. Missing fields are absent from the result.
    public static func values(
        for keys: [String],
        prefix: String,
        in data: Data
    ) -> [String: String]? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetType(source) as String? == UTType.jpeg.identifier,
              let metadata = CGImageSourceCopyMetadataAtIndex(source, 0, nil) else {
            return nil
        }
        return values(for: keys, prefix: prefix, metadata: metadata)
    }

    /// Reads the named fields from a JPEG file without decoding its pixels.
    public static func values(
        for keys: [String],
        prefix: String,
        at url: URL
    ) -> [String: String]? {
        let options = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, options),
              CGImageSourceGetType(source) as String? == UTType.jpeg.identifier,
              let metadata = CGImageSourceCopyMetadataAtIndex(source, 0, nil) else {
            return nil
        }
        return values(for: keys, prefix: prefix, metadata: metadata)
    }

    private static func values(
        for keys: [String],
        prefix: String,
        metadata: CGImageMetadata
    ) -> [String: String]? {
        var result: [String: String] = [:]
        for key in keys {
            if let value = CGImageMetadataCopyStringValueWithPath(metadata, nil, "\(prefix):\(key)" as CFString) {
                result[key] = value as String
            }
        }
        return result
    }
}
