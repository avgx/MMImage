# MMImage

Still-image validation, decoding, encoding and downscaling for the MM stack.

## Why

JPEG validation and ImageIO code was repeated in MMUIKit, MMKit and
FrameCache. This package keeps one implementation with one set of tests.

## Boundaries

- No network. HTTP and multipart loading live in Get.
- No UI and no MMKit dependency. Display frames live in MMUIKit.
- The package returns `CGImage` and `Data`; the caller decides how to present
  or store them.

## What it does

- Checks that data is a complete JPEG or PNG. Image I/O can report a partial
  JPEG as an image, so the end marker is checked before a decode is trusted.
- Reports `notAnImage` for other data and `truncated` for an incomplete image.
- Decodes full pixels or a thumbnail, never scaling up.
- Encodes JPEG with a clamped quality.
- Resizes with the aspect kept.
- Prepares a frame for storage: encoded data that needs no downscale is kept
  as given; otherwise it is decoded at the target size and encoded as JPEG.
- Reads and writes XMP string fields in JPEG without recompressing the image.
  The namespace is a URI; a URN is enough.

## Usage

```swift
import MMImage

switch ImageCoding.inspect(data) {
case .success(let image):
    let cgImage = ImageCoding.decode(image)
    let preview = ImageCoding.decode(image, maxPixelSize: 320)
case .failure(let reason):
    // .notAnImage or .truncated
    break
}

let jpeg = ImageCoding.encodeJPEG(cgImage, quality: 0.8)

let (stored, size) = try await ImageCoding.prepare(
    .image(cgImage),
    height: 360,
    quality: 0.8,
    requireJPEG: true
)

let tagged = JPEGMetadata.embedding(
    ["name": "front door"],
    namespace: "urn:avgx:example:1.0",
    prefix: "ex",
    in: jpeg
)
let fields = JPEGMetadata.values(for: ["name"], prefix: "ex", in: tagged ?? Data())
```

## Platforms

iOS 15+, macOS 13+, tvOS 15+, visionOS 1+. Swift 6.
