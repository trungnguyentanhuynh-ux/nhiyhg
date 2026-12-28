import Foundation
import CoreGraphics
import UIKit

final class TerrainBuffer {
    let width: Int
    let height: Int
    private var pixels: [UInt8]
    private var cachedImage: CGImage?
    private var dirty: Bool = true
    let styleIndex: Int

    init(width: Int, height: Int, styleIndex: Int) {
        self.width = max(400, width)
        self.height = max(300, height)
        self.styleIndex = styleIndex
        self.pixels = [UInt8](repeating: 0, count: self.width * self.height * 4)
    }

    func loadOriginalMap(_ mapData: ArmyRawMapData, loader: ArmyAssetLoader) {
        clear()
        let bytesPerRow = width * 4
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue

        // Pick terrain palette by mapType for any unbundled brick fallback
        let topPalette: [UIColor] = [
            UIColor(red: 0.72, green: 0.88, blue: 0.96, alpha: 1.0), // Ice
            UIColor(red: 0.84, green: 0.70, blue: 0.40, alpha: 1.0), // Sand
            UIColor(red: 0.38, green: 0.68, blue: 0.40, alpha: 1.0), // Grass
            UIColor(red: 0.56, green: 0.62, blue: 0.70, alpha: 1.0)  // Steel
        ]
        let bodyPalette: [UIColor] = [
            UIColor(red: 0.30, green: 0.44, blue: 0.58, alpha: 1.0),
            UIColor(red: 0.52, green: 0.39, blue: 0.22, alpha: 1.0),
            UIColor(red: 0.34, green: 0.27, blue: 0.22, alpha: 1.0),
            UIColor(red: 0.24, green: 0.28, blue: 0.35, alpha: 1.0)
        ]
        let pIdx = abs(mapData.mapType) % 4

        pixels.withUnsafeMutableBytes { rawBuf in
            guard let ptr = rawBuf.baseAddress else { return }
            guard let ctx = CGContext(
                data: ptr,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: bytesPerRow,
                space: colorSpace,
                bitmapInfo: bitmapInfo
            ) else { return }

            ctx.translateBy(x: 0, y: CGFloat(height))
            ctx.scaleBy(x: 1, y: -1)
            ctx.interpolationQuality = .none

            var drewAny = false
            for brick in mapData.bricks {
                if let img = loader.brickImage(id: brick.id) {
                    let logicalW = max(8, CGFloat(img.width) / 4.0)
                    let logicalH = max(8, CGFloat(img.height) / 4.0)
                    ctx.saveGState()
                    ctx.translateBy(x: CGFloat(brick.x), y: CGFloat(brick.y) + logicalH)
                    ctx.scaleBy(x: 1, y: -1)
                    ctx.draw(img, in: CGRect(x: 0, y: 0, width: logicalW, height: logicalH))
                    ctx.restoreGState()
                    drewAny = true
                } else {
                    let bx = CGFloat(brick.x)
                    let by = CGFloat(brick.y)
                    let bw: CGFloat = 112
                    let bh: CGFloat = 32
                    ctx.setFillColor(UIColor(red: 0.11, green: 0.13, blue: 0.18, alpha: 1.0).cgColor)
                    ctx.fill(CGRect(x: bx, y: by, width: bw, height: bh))
                    ctx.setFillColor(bodyPalette[pIdx].cgColor)
                    ctx.fill(CGRect(x: bx + 2, y: by + 2, width: bw - 4, height: bh - 4))
                    ctx.setFillColor(topPalette[pIdx].cgColor)
                    ctx.fill(CGRect(x: bx + 2, y: by + 2, width: bw - 4, height: 6))
                    // Subtle brick seams
                    ctx.setFillColor(UIColor(white: 0.0, alpha: 0.25).cgColor)
                    for sx in stride(from: bx + 24, to: bx + bw - 8, by: 24) {
                        ctx.fill(CGRect(x: sx, y: by + 8, width: 2, height: bh - 10))
                    }
                    ctx.fill(CGRect(x: bx + 2, y: by + 18, width: bw - 4, height: 2))
                    drewAny = true
                }
            }

            if !drewAny {
                ctx.setFillColor(bodyPalette[pIdx].cgColor)
                ctx.fill(CGRect(x: 40, y: CGFloat(height - 140), width: CGFloat(width - 80), height: 140))
            }
        }
        dirty = true
    }

    func generateProcedural(styleIndex: Int) {
        clear()
        let bytesPerRow = width * 4
        let topColors: [(UInt8, UInt8, UInt8)] = [
            (175, 220, 245),
            (196, 158, 92),
            (92, 168, 108),
            (116, 134, 154)
        ]
        let bodyColors: [(UInt8, UInt8, UInt8)] = [
            (64, 96, 128),
            (126, 94, 54),
            (62, 52, 46),
            (54, 62, 74)
        ]
        let deepColors: [(UInt8, UInt8, UInt8)] = [
            (36, 54, 78),
            (84, 60, 36),
            (34, 28, 26),
            (28, 34, 42)
        ]
        let s = max(0, min(3, styleIndex))
        let topC = topColors[s]
        let bodyC = bodyColors[s]
        let deepC = deepColors[s]

        for x in 0..<width {
            let nx = Double(x) / Double(width)
            let surfY = Int(390.0 + sin(nx * .pi * 2.4) * 32.0 + cos(nx * .pi * 6.0) * 10.0)
            let startY = max(0, min(height - 1, surfY))
            for y in startY..<height {
                let d = y - startY
                let offset = y * bytesPerRow + x * 4
                let checker = ((x / 8) + (y / 8)) % 2 == 0
                let jitter: Int = checker ? 6 : -5
                let base = d < 10 ? topC : (d < 64 ? bodyC : deepC)
                pixels[offset] = UInt8(max(0, min(255, Int(base.0) + jitter)))
                pixels[offset + 1] = UInt8(max(0, min(255, Int(base.1) + jitter)))
                pixels[offset + 2] = UInt8(max(0, min(255, Int(base.2) + jitter)))
                pixels[offset + 3] = 255
            }
        }
        dirty = true
    }

    func clear() {
        for i in stride(from: 0, to: pixels.count, by: 1) {
            pixels[i] = 0
        }
        dirty = true
    }

    func isSolid(x: Int, y: Int) -> Bool {
        if x < 0 || x >= width || y < 0 || y >= height { return false }
        return pixels[(y * width + x) * 4 + 3] > 110
    }

    func findSpawnY(aroundX x: Int, fallbackY: Int) -> Double {
        let cx = max(0, min(width - 1, x))
        for y in 20..<height {
            if isSolid(x: cx, y: y) {
                return Double(y)
            }
        }
        // Scan nearby columns if exact x is a gap
        for radius in stride(from: 8, through: 160, by: 8) {
            for sign in [-1, 1] {
                let tx = max(12, min(width - 12, cx + sign * radius))
                for y in 20..<height {
                    if isSolid(x: tx, y: y) {
                        return Double(y)
                    }
                }
            }
        }
        return Double(fallbackY)
    }

    func findSolidSpawnX(preferredX: Int) -> Int {
        let cx = max(16, min(width - 16, preferredX))
        for y in 20..<height {
            if isSolid(x: cx, y: y) { return cx }
        }
        for radius in stride(from: 10, through: width / 2, by: 10) {
            for sign in [1, -1] {
                let tx = max(24, min(width - 24, cx + sign * radius))
                for y in 20..<height {
                    if isSolid(x: tx, y: y) { return tx }
                }
            }
        }
        return cx
    }

    func carveCrater(cx: Int, cy: Int, radius: Int) {
        let r = max(8, radius)
        let scorchR = r + 6
        let minX = max(0, cx - scorchR)
        let maxX = min(width - 1, cx + scorchR)
        let minY = max(0, cy - scorchR)
        let maxY = min(height - 1, cy + scorchR)
        let r2 = r * r
        let sr2 = scorchR * scorchR
        let bytesPerRow = width * 4

        for y in minY...maxY {
            let dy = y - cy
            for x in minX...maxX {
                let dx = x - cx
                let dist2 = dx * dx + dy * dy
                let off = y * bytesPerRow + x * 4
                if dist2 <= r2 {
                    pixels[off] = 0
                    pixels[off + 1] = 0
                    pixels[off + 2] = 0
                    pixels[off + 3] = 0
                } else if dist2 <= sr2 && pixels[off + 3] > 110 {
                    pixels[off] = UInt8(Double(pixels[off]) * 0.45)
                    pixels[off + 1] = UInt8(Double(pixels[off + 1]) * 0.42)
                    pixels[off + 2] = UInt8(Double(pixels[off + 2]) * 0.40)
                }
            }
        }
        dirty = true
    }

    func makeCGImage() -> CGImage? {
        if !dirty, let cached = cachedImage {
            return cached
        }
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        let data = Data(pixels)
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        let cg = CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGBitmapInfo(rawValue: bitmapInfo),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
        cachedImage = cg
        dirty = false
        return cg
    }
}
