import AppKit
import CoreGraphics

enum IconAnalyzer {
    private static let sampleSize = 256

    /// アイコンから鮮やかな代表色（テーマカラー）を抽出する
    static func extractAccentColor(from image: NSImage) -> RGBColor {
        guard let rgba = renderRGBA(image: image, size: 128) else {
            return .defaultSlate
        }

        var weightedR = 0.0
        var weightedG = 0.0
        var weightedB = 0.0
        var totalWeight = 0.0

        let count = 128 * 128
        for i in 0..<count {
            let offset = i * 4
            let r = Double(rgba[offset]) / 255.0
            let g = Double(rgba[offset + 1]) / 255.0
            let b = Double(rgba[offset + 2]) / 255.0
            let a = Double(rgba[offset + 3]) / 255.0

            if a < 0.4 { continue }

            let maxC = max(r, g, b)
            let minC = min(r, g, b)
            let saturation = maxC > 0 ? (maxC - minC) / maxC : 0
            let brightness = maxC

            // 真っ白・真っ黒・無彩色に近いピクセルは重みを下げる
            if brightness > 0.93 && saturation < 0.14 { continue }
            if brightness < 0.12 { continue }

            let weight = a * (0.2 + saturation * 2.2)
            weightedR += r * weight
            weightedG += g * weight
            weightedB += b * weight
            totalWeight += weight
        }

        guard totalWeight > 10.0 else {
            return .defaultSlate
        }

        return RGBColor(
            r: min(max(weightedR / totalWeight, 0.06), 0.92),
            g: min(max(weightedG / totalWeight, 0.06), 0.92),
            b: min(max(weightedB / totalWeight, 0.06), 0.92)
        )
    }

    /// 白い四角背景などの均一な外周背景を BFS で検出し、透明化する（スマート背景除去）
    static func stripOuterUniformBackground(from image: NSImage) -> NSImage {
        let size = sampleSize
        guard var rgba = renderRGBA(image: image, size: size) else {
            return image
        }

        // 外周から透明領域を抜けて最初に見つかる「不透明な枠色」を複数方向からサンプリング
        var seedPoints: [(Int, Int)] = []
        let probeLines: [[(Int, Int)]] = [
            // 上辺中央から下へ
            (8..<(size / 3)).map { (size / 2, $0) },
            // 下辺中央から上へ
            (8..<(size / 3)).map { (size / 2, size - 1 - $0) },
            // 左辺中央から右へ
            (8..<(size / 3)).map { ($0, size / 2) },
            // 右辺中央から左へ
            (8..<(size / 3)).map { (size - 1 - $0, size / 2) },
            // 斜め45度（角丸の角あたり）
            (12..<(size / 3)).map { ($0, $0) },
            (12..<(size / 3)).map { (size - 1 - $0, $0) }
        ]

        var sampledColors: [(Double, Double, Double)] = []
        for line in probeLines {
            for (x, y) in line {
                let idx = (y * size + x) * 4
                let a = rgba[idx + 3]
                if a > 220 {
                    let r = Double(rgba[idx])
                    let g = Double(rgba[idx + 1])
                    let b = Double(rgba[idx + 2])
                    sampledColors.append((r, g, b))
                    seedPoints.append((x, y))
                    break
                }
            }
        }

        guard sampledColors.count >= 3 else {
            return image
        }

        // サンプル色同士が十分近いか（＝単色の背景枠があるか）判定
        let base = sampledColors[0]
        let matchingCount = sampledColors.filter { c in
            abs(c.0 - base.0) + abs(c.1 - base.1) + abs(c.2 - base.2) < 42
        }.count

        // 単色枠（例：白背景や黒背景）でなければそのまま返す（Chromeの地球儀やカラフルアイコンなど）
        guard matchingCount >= 3 else {
            return image
        }

        // BFS で外周と連結している同色背景ピクセルを除去
        var visited = [Bool](repeating: false, count: size * size)
        var queue: [(Int, Int)] = []
        queue.reserveCapacity(size * 4)

        for (sx, sy) in seedPoints {
            let p = sy * size + sx
            if !visited[p] {
                visited[p] = true
                queue.append((sx, sy))
            }
        }

        let tolerance = 46.0
        var head = 0
        var removedCount = 0

        while head < queue.count {
            let (x, y) = queue[head]
            head += 1

            let idx = (y * size + x) * 4
            let a = Double(rgba[idx + 3])
            if a < 10 {
                // 透明領域も通過して隣接探索
            } else {
                let r = Double(rgba[idx])
                let g = Double(rgba[idx + 1])
                let b = Double(rgba[idx + 2])
                let dist = abs(r - base.0) + abs(g - base.1) + abs(b - base.2)

                if dist > tolerance {
                    // 境界のアンチエイリアス部分を少し半透明にして滑らかにする
                    if dist < tolerance + 28.0 {
                        let factor = (dist - tolerance) / 28.0
                        rgba[idx + 3] = UInt8(min(255, max(0, Int(a * factor))))
                    }
                    continue
                }

                rgba[idx + 3] = 0
                removedCount += 1
            }

            let neighbors = [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)]
            for (nx, ny) in neighbors {
                guard nx >= 0, nx < size, ny >= 0, ny < size else { continue }
                let np = ny * size + nx
                if !visited[np] {
                    visited[np] = true
                    queue.append((nx, ny))
                }
            }
        }

        // 背景をほとんど消せなかった場合は元画像を返す
        guard removedCount > 400 else {
            return image
        }

        return makeNSImage(fromRGBA: rgba, size: size) ?? image
    }

    /// 外周の透明領域・単色枠を取り除き、中身のアイコン本体だけにタイトにクロップする
    static func cropToContentBounds(from image: NSImage) -> NSImage {
        let stripped = stripOuterUniformBackground(from: image)
        let size = sampleSize
        guard let rgba = renderRGBA(image: stripped, size: size) else {
            return stripped
        }

        var minX = size
        var maxX = -1
        var minY = size
        var maxY = -1

        for y in 0..<size {
            for x in 0..<size {
                let a = rgba[(y * size + x) * 4 + 3]
                if a > 25 {
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                    if y < minY { minY = y }
                    if y > maxY { maxY = y }
                }
            }
        }

        guard maxX > minX, maxY > minY else {
            return stripped
        }

        let contentW = maxX - minX + 1
        let contentH = maxY - minY + 1
        let side = max(contentW, contentH)

        // 中身が元画像のほぼ全体（92%以上）を占めているなら、元画像のまま返す
        if side >= Int(Double(size) * 0.92) {
            return image
        }

        let centerX = (minX + maxX) / 2
        let centerY = (minY + maxY) / 2
        let cropRect = CGRect(
            x: max(0, centerX - side / 2),
            y: max(0, centerY - side / 2),
            width: min(size, side),
            height: min(size, side)
        )

        guard let fullCG = makeCGImage(fromRGBA: rgba, size: size),
              let croppedCG = fullCG.cropping(to: cropRect) else {
            return stripped
        }

        return NSImage(cgImage: croppedCG, size: NSSize(width: side, height: side))
    }

    private static func makeCGImage(fromRGBA bytes: [UInt8], size: Int) -> CGImage? {
        var mutableBytes = bytes
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: &mutableBytes,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: size * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }
        return context.makeImage()
    }

    private static func renderRGBA(image: NSImage, size: Int) -> [UInt8]? {
        var bytes = [UInt8](repeating: 0, count: size * size * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: &bytes,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: size * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        let nsContext = NSGraphicsContext(cgContext: context, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsContext
        image.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
        NSGraphicsContext.restoreGraphicsState()

        return bytes
    }

    private static func makeNSImage(fromRGBA bytes: [UInt8], size: Int) -> NSImage? {
        var mutableBytes = bytes
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: &mutableBytes,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: size * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ),
        let cgImage = context.makeImage() else {
            return nil
        }
        return NSImage(cgImage: cgImage, size: NSSize(width: size, height: size))
    }
}
