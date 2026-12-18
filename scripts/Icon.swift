import AppKit

// A transparent canvas with a single pastel disc. The gradient starts at the top right.
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let n = size * scale
        let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8,
                                     samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                     bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: image)!
        NSGraphicsContext.current = context
        let gc = context.cgContext
        let factor = CGFloat(n) / 1024
        gc.scaleBy(x: factor, y: factor)
        gc.translateBy(x: 0, y: 1024)
        gc.scaleBy(x: 1, y: -1)
        let colors = [0xFFF0C3, 0xFFDEB5, 0xFFBE96, 0xF57D40].map { rgb in
            NSColor(srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat(rgb >> 8 & 255) / 255,
                    blue: CGFloat(rgb & 255) / 255, alpha: 1).cgColor
        }
        let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                                  colors: colors as CFArray, locations: [0, 0.39, 0.72, 1])!
        gc.addEllipse(in: CGRect(x: 88, y: 88, width: 848, height: 848))
        gc.clip()
        gc.drawLinearGradient(gradient, start: CGPoint(x: 631, y: 105), end: CGPoint(x: 393, y: 919),
                              options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        let suffix = scale == 1 ? "" : "@2x"
        let path = ".build/Dayfold.iconset/icon_\(size)x\(size)\(suffix).png"
        try image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
    }
}
