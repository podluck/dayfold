import CoreGraphics
import Foundation
import ImageIO

/// Render into a standard colour space before encoding. The default screen
/// profile can include the hardware identifier of the connected display.
func publicPreviewPNG(_ source: CGImage) throws -> Data {
    let w = source.width, h = source.height
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
          let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8,
                              bytesPerRow: 0, space: space,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { throw CocoaError(.fileWriteUnknown) }
    ctx.draw(source, in: CGRect(x: 0, y: 0, width: w, height: h))
    let buffer = NSMutableData()
    guard let image = ctx.makeImage(),
          let dest = CGImageDestinationCreateWithData(buffer, "public.png" as CFString, 1, nil)
    else { throw CocoaError(.fileWriteUnknown) }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { throw CocoaError(.fileWriteUnknown) }

    // Only keep the essential chunks of the RGB/RGBA image. ImageIO can
    // attach EXIF or an ICC profile even when no properties were supplied.
    let bytes = buffer as Data
    var png = Data(bytes.prefix(8))
    var offset = 8
    while offset + 12 <= bytes.count {
        let length = bytes[offset..<(offset + 4)].reduce(0) { $0 * 256 + Int($1) }
        let end = offset + length + 12
        guard end <= bytes.count else { throw CocoaError(.fileReadCorruptFile) }
        let kind = String(decoding: bytes[(offset + 4)..<(offset + 8)], as: UTF8.self)
        if ["IHDR", "PLTE", "tRNS", "IDAT", "IEND"].contains(kind) {
            png.append(bytes[offset..<end])
        }
        if kind == "IHDR" {
            // PNG sRGB chunk, perceptual rendering intent, including its CRC.
            png.append(contentsOf: [0, 0, 0, 1, 115, 82, 71, 66, 0, 174, 206, 28, 233])
        }
        offset = end
    }
    guard offset == bytes.count else { throw CocoaError(.fileReadCorruptFile) }
    return png
}
