import AppKit
import SwiftUI

struct GlassDockIconView: View {
    var body: some View {
        ZStack {
            let shape = RoundedRectangle(cornerRadius: 184, style: .continuous)

            ZStack {
                // 深みのあるアクア〜サファイアのベース
                LinearGradient(
                    colors: [
                        Color(red: 0.08, green: 0.30, blue: 0.56),
                        Color(red: 0.08, green: 0.55, blue: 0.72),
                        Color(red: 0.16, green: 0.24, blue: 0.52)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                // 内部発光オーブ
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 0.45, green: 0.94, blue: 1.0).opacity(0.68),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 20,
                            endRadius: 380
                        )
                    )
                    .frame(width: 760, height: 760)
                    .offset(x: -160, y: -180)

                // 上部曲面スペキュラハイライト
                Ellipse()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.48),
                                Color.white.opacity(0.08),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 880, height: 480)
                    .offset(y: -250)
                    .blur(radius: 6)

                // 中央のフローティングガラスプレート（Dock を象徴）
                ZStack {
                    RoundedRectangle(cornerRadius: 110, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.32),
                                    Color.white.opacity(0.10),
                                    Color.white.opacity(0.20)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 520, height: 520)
                        .shadow(color: .black.opacity(0.24), radius: 24, x: 0, y: 14)

                    RoundedRectangle(cornerRadius: 110, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.88),
                                    Color.white.opacity(0.20),
                                    Color.white.opacity(0.55)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 5
                        )
                        .frame(width: 520, height: 520)

                    Image(systemName: "square.grid.2x2.fill")
                        .font(.system(size: 235, weight: .semibold))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    Color.white,
                                    Color(red: 0.78, green: 0.96, blue: 1.0)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow(color: .black.opacity(0.22), radius: 14, x: 0, y: 8)
                }
            }
            .frame(width: 824, height: 824)
            .clipShape(shape)
            .overlay(
                shape
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.86),
                                Color.white.opacity(0.22),
                                Color.cyan.opacity(0.35),
                                Color.white.opacity(0.48)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 6
                    )
            )
            .overlay(
                shape
                    .inset(by: 4)
                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 2)
            )
            .shadow(color: .black.opacity(0.38), radius: 26, x: 0, y: 16)
        }
        .frame(width: 1024, height: 1024)
        .background(Color.clear)
    }
}

@MainActor
func renderIcon() {
    let args = CommandLine.arguments
    guard args.count >= 2 else {
        fputs("Usage: swift generate_icon.swift <output_png_path>\n", stderr)
        exit(1)
    }
    let outputPath = args[1]

    _ = NSApplication.shared

    let renderer = ImageRenderer(content: GlassDockIconView())
    renderer.scale = 1.0

    guard let cgImage = renderer.cgImage else {
        fputs("Failed to render CGImage\n", stderr)
        exit(1)
    }

    let bitmap = NSBitmapImageRep(cgImage: cgImage)
    guard let pngData = bitmap.representation(using: .png, properties: [:]) else {
        fputs("Failed to encode PNG\n", stderr)
        exit(1)
    }

    do {
        try pngData.write(to: URL(fileURLWithPath: outputPath))
    } catch {
        fputs("Failed to write PNG: \(error)\n", stderr)
        exit(1)
    }
}

MainActor.assumeIsolated {
    renderIcon()
}
