import CoreGraphics
import Foundation
import Testing
@testable import MMImage

private func makeImage(width: Int, height: Int) -> CGImage {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    context.setFillColor(CGColor(red: 0.2, green: 0.5, blue: 0.8, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    return context.makeImage()!
}

private func jpeg(width: Int = 64, height: Int = 48) -> Data {
    ImageCoding.encodeJPEG(makeImage(width: width, height: height), quality: 0.8)!
}

private func png(width: Int = 64, height: Int = 48) -> Data {
    ImageCoding.encodePNG(makeImage(width: width, height: height))!
}

@Test func validJPEGInspectsAndDecodes() throws {
    let data = jpeg()
    let inspected = try #require(try? ImageCoding.inspect(data).get())

    #expect(inspected.type == .jpeg)
    #expect(inspected.pixelSize == PixelSize(width: 64, height: 48))
    let image = try #require(ImageCoding.decode(inspected))
    #expect(image.width == 64)
    #expect(image.height == 48)
}

@Test func truncatedJPEGIsTruncated() {
    let data = jpeg().dropLast(2)

    #expect(ImageCoding.inspect(Data(data)) == .failure(.truncated))
}

@Test func htmlIsNotAnImage() {
    let data = Data("<html><body>Error</body></html>".utf8)

    #expect(ImageCoding.inspect(data) == .failure(.notAnImage))
}

@Test func pngInspectsAndDecodes() throws {
    let data = png()
    let inspected = try #require(try? ImageCoding.inspect(data).get())

    #expect(inspected.type == .png)
    #expect(inspected.pixelSize == PixelSize(width: 64, height: 48))
    #expect(ImageCoding.decode(inspected)?.width == 64)
}

@Test func truncatedPNGIsTruncated() {
    let data = png().dropLast(8)

    #expect(ImageCoding.inspect(Data(data)) == .failure(.truncated))
}

@Test func prepareKeepsEncodedDataWhenNoDownscale() throws {
    let data = jpeg()
    let prepared = try ImageCoding.prepareNow(.encoded(data), height: 360, quality: 0.8)

    #expect(prepared.data == data)
    #expect(prepared.size == PixelSize(width: 64, height: 48))
}

@Test func prepareDownscalesEncodedData() throws {
    let data = jpeg(width: 640, height: 480)
    let prepared = try ImageCoding.prepareNow(.encoded(data), height: 240, quality: 0.8)

    #expect(prepared.size == PixelSize(width: 320, height: 240))
    #expect(ImageCoding.pixelSize(of: prepared.data) == prepared.size)
}

@Test func prepareEncodesDecodedImage() throws {
    let image = makeImage(width: 640, height: 480)
    let prepared = try ImageCoding.prepareNow(.image(image), height: 240, quality: 0.8)

    #expect(prepared.size == PixelSize(width: 320, height: 240))
    #expect(ImageCoding.inspect(prepared.data).isSuccess)
}

@Test func prepareNeverScalesUp() throws {
    let image = makeImage(width: 64, height: 48)
    let prepared = try ImageCoding.prepareNow(.image(image), height: 240, quality: 0.8)

    #expect(prepared.size == PixelSize(width: 64, height: 48))
}

@Test func prepareRequiresJPEGForPNG() throws {
    let data = png(width: 64, height: 48)
    let prepared = try ImageCoding.prepareNow(.encoded(data), height: nil, quality: 0.8, requireJPEG: true)
    let inspected = try #require(try? ImageCoding.inspect(prepared.data).get())

    #expect(inspected.type == .jpeg)
    #expect(inspected.pixelSize == PixelSize(width: 64, height: 48))
}

@Test func concurrentPrepareMatchesSynchronousResult() async throws {
    let image = makeImage(width: 320, height: 240)
    let prepared = try await ImageCoding.prepare(.image(image), height: 120, quality: 0.7)

    #expect(prepared.size == PixelSize(width: 160, height: 120))
    #expect(ImageCoding.inspect(prepared.data).isSuccess)
}

private extension Result {
    var isSuccess: Bool {
        if case .success = self { return true }
        return false
    }
}

@Test func jpegMetadataRoundTripsWithShortURN() throws {
    let embedded = try #require(
        JPEGMetadata.embedding(
            ["version": "3", "name": "hello", "empty": ""],
            namespace: "urn:avgx:framecache:1.0",
            prefix: "fc",
            in: jpeg()
        )
    )
    let values = try #require(
        JPEGMetadata.values(for: ["version", "name", "empty", "missing"], prefix: "fc", in: embedded)
    )

    #expect(values["version"] == "3")
    #expect(values["name"] == "hello")
    #expect(values["empty"] == nil)
    #expect(values["missing"] == nil)
    #expect(ImageCoding.inspect(embedded).isSuccess)
}

@Test func jpegMetadataRejectsNonJPEGInput() {
    let data = png()

    #expect(JPEGMetadata.embedding(["x": "1"], namespace: "urn:avgx:test:1", prefix: "t", in: data) == nil)
}
