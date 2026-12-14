import AppKit
import SwiftUI

struct GlassRenderedIconView: View {
    let sourceImage: NSImage
    let style: GlassStyle
    let accentColor: RGBColor
    let zoomScale: Double
    let canvasSize: CGFloat

    private var squircleSize: CGFloat { canvasSize * (824.0 / 1024.0) }
    private var cornerRadius: CGFloat { canvasSize * (184.0 / 1024.0) }
    private var scaleFactor: CGFloat { canvasSize / 1024.0 }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        ZStack {
            switch style {
            case .cropAndFit:
                cropAndFitLayer(shape: shape)
            case .cleanWhite:
                cleanWhiteLayer(shape: shape)
            case .tintedGlass:
                tintedGlassLayer(shape: shape)
            case .clearGlass:
                clearGlassLayer(shape: shape)
            }
        }
        .frame(width: canvasSize, height: canvasSize)
    }

    // MARK: - 1. 枠消し拡大（Crop & Fit）

    @ViewBuilder
    private func cropAndFitLayer(shape: RoundedRectangle) -> some View {
        ZStack {
            // macOS 26 の強制グレー枠を確実に防ぐための不透明クリーン白ベース
            LinearGradient(
                colors: [
                    Color.white,
                    Color(red: 0.96, green: 0.97, blue: 0.99)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // 外枠をトリミングした中身を拡大してフィット
            Image(nsImage: sourceImage)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fill)
                .frame(
                    width: squircleSize * zoomScale,
                    height: squircleSize * zoomScale
                )
        }
        .frame(width: squircleSize, height: squircleSize)
        .clipShape(shape)
        .overlay(
            shape
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.60),
                            Color.white.opacity(0.12),
                            Color.white.opacity(0.30)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: max(1.0, 3.0 * scaleFactor)
                )
        )
        .shadow(color: .black.opacity(0.28), radius: 22 * scaleFactor, x: 0, y: 12 * scaleFactor)
    }

    // MARK: - 2. クリーン白タイル（Chrome風）

    @ViewBuilder
    private func cleanWhiteLayer(shape: RoundedRectangle) -> some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color.white,
                    Color(red: 0.95, green: 0.96, blue: 0.98)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            Image(nsImage: sourceImage)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(
                    width: 540 * scaleFactor * zoomScale,
                    height: 540 * scaleFactor * zoomScale
                )
                .shadow(color: .black.opacity(0.12), radius: 10 * scaleFactor, x: 0, y: 5 * scaleFactor)
        }
        .frame(width: squircleSize, height: squircleSize)
        .clipShape(shape)
        .overlay(
            shape
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.85),
                            Color.black.opacity(0.06)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: max(1.0, 3.0 * scaleFactor)
                )
        )
        .shadow(color: .black.opacity(0.28), radius: 22 * scaleFactor, x: 0, y: 12 * scaleFactor)
    }

    // MARK: - 3. カラーガラス（Apple 純正風）

    @ViewBuilder
    private func tintedGlassLayer(shape: RoundedRectangle) -> some View {
        let base = accentColor.swiftUIColor

        ZStack {
            LinearGradient(
                colors: [
                    base.opacity(0.95),
                    base.opacity(0.75),
                    Color(red: 0.08, green: 0.14, blue: 0.26).opacity(0.88)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.45),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 10 * scaleFactor,
                        endRadius: 360 * scaleFactor
                    )
                )
                .frame(width: 720 * scaleFactor, height: 720 * scaleFactor)
                .offset(x: -180 * scaleFactor, y: -190 * scaleFactor)

            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.42),
                            Color.white.opacity(0.08),
                            Color.clear
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 880 * scaleFactor, height: 480 * scaleFactor)
                .offset(y: -245 * scaleFactor)
                .blur(radius: 6 * scaleFactor)

            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.32),
                                Color.white.opacity(0.10),
                                Color.white.opacity(0.18)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 540 * scaleFactor, height: 540 * scaleFactor)
                    .shadow(color: .black.opacity(0.22), radius: 20 * scaleFactor, x: 0, y: 12 * scaleFactor)

                Circle()
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.85),
                                Color.white.opacity(0.18),
                                Color.white.opacity(0.50)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: max(1.0, 4.5 * scaleFactor)
                    )
                    .frame(width: 540 * scaleFactor, height: 540 * scaleFactor)

                Image(nsImage: sourceImage)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(
                        width: 390 * scaleFactor * zoomScale,
                        height: 390 * scaleFactor * zoomScale
                    )
                    .shadow(color: .black.opacity(0.24), radius: 12 * scaleFactor, x: 0, y: 7 * scaleFactor)
            }
        }
        .frame(width: squircleSize, height: squircleSize)
        .clipShape(shape)
        .overlay(glassRimOverlay(shape: shape, highlightOpacity: 0.82))
        .shadow(color: .black.opacity(0.35), radius: 24 * scaleFactor, x: 0, y: 15 * scaleFactor)
    }

    // MARK: - 4. クリアガラス

    @ViewBuilder
    private func clearGlassLayer(shape: RoundedRectangle) -> some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.90, green: 0.94, blue: 0.99).opacity(0.62),
                    Color(red: 0.68, green: 0.76, blue: 0.88).opacity(0.42),
                    accentColor.swiftUIColor.opacity(0.28),
                    Color(red: 0.85, green: 0.91, blue: 0.98).opacity(0.50)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [
                    Color.white.opacity(0.55),
                    Color.clear
                ],
                center: UnitPoint(x: 0.25, y: 0.18),
                startRadius: 10 * scaleFactor,
                endRadius: 520 * scaleFactor
            )

            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.65),
                            Color.white.opacity(0.12),
                            Color.clear
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 860 * scaleFactor, height: 460 * scaleFactor)
                .offset(y: -250 * scaleFactor)
                .blur(radius: 5 * scaleFactor)

            Image(nsImage: sourceImage)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(
                    width: 500 * scaleFactor * zoomScale,
                    height: 500 * scaleFactor * zoomScale
                )
                .shadow(color: .black.opacity(0.26), radius: 18 * scaleFactor, x: 0, y: 10 * scaleFactor)
        }
        .frame(width: squircleSize, height: squircleSize)
        .clipShape(shape)
        .overlay(glassRimOverlay(shape: shape, highlightOpacity: 0.92))
        .shadow(color: .black.opacity(0.32), radius: 22 * scaleFactor, x: 0, y: 14 * scaleFactor)
    }

    // MARK: - 共通：リキッドグラスの屈折リムライト

    @ViewBuilder
    private func glassRimOverlay(shape: RoundedRectangle, highlightOpacity: Double) -> some View {
        ZStack {
            shape
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(highlightOpacity),
                            Color.white.opacity(0.20),
                            Color.cyan.opacity(0.28),
                            Color.white.opacity(0.48)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: max(1.0, 6.0 * scaleFactor)
                )

            shape
                .inset(by: max(0.5, 4.0 * scaleFactor))
                .strokeBorder(
                    Color.white.opacity(0.20),
                    lineWidth: max(0.5, 2.0 * scaleFactor)
                )
        }
    }
}

@MainActor
enum GlassIconRenderer {
    static func renderIcon(
        for item: DockAppItem,
        outputSize: CGFloat = 1024
    ) -> NSImage? {
        let baseImage: NSImage
        switch item.style {
        case .cropAndFit:
            if item.stripBackground {
                if let cached = item.croppedImage {
                    baseImage = cached
                } else {
                    let cropped = IconAnalyzer.cropToContentBounds(from: item.originalImage)
                    item.croppedImage = cropped
                    baseImage = cropped
                }
            } else {
                baseImage = item.originalImage
            }
        case .cleanWhite, .tintedGlass, .clearGlass:
            if item.stripBackground {
                if let cached = item.strippedImage {
                    baseImage = cached
                } else {
                    let stripped = IconAnalyzer.stripOuterUniformBackground(from: item.originalImage)
                    item.strippedImage = stripped
                    baseImage = stripped
                }
            } else {
                baseImage = item.originalImage
            }
        }

        let view = GlassRenderedIconView(
            sourceImage: baseImage,
            style: item.style,
            accentColor: item.accentColor,
            zoomScale: item.zoomScale,
            canvasSize: outputSize
        )

        let renderer = ImageRenderer(content: view)
        renderer.scale = 1.0
        guard let cgImage = renderer.cgImage else { return nil }
        return NSImage(cgImage: cgImage, size: NSSize(width: outputSize, height: outputSize))
    }
}
