import AppKit
import SwiftUI

enum GlassStyle: String, CaseIterable, Codable, Identifiable, Sendable {
    case cropAndFit = "cropAndFit"
    case cleanWhite = "cleanWhite"
    case tintedGlass = "tintedGlass"
    case clearGlass = "clearGlass"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cropAndFit:
            return "枠消し拡大"
        case .cleanWhite:
            return "クリーン白"
        case .tintedGlass:
            return "カラーガラス"
        case .clearGlass:
            return "クリアガラス"
        }
    }

    var subtitle: String {
        switch self {
        case .cropAndFit:
            return "外側のグレー枠・余白を切り落として中身をスクワークルいっぱいに拡大します"
        case .cleanWhite:
            return "グレー枠を消して Chrome のような純白スクワークルにロゴを配置します"
        case .tintedGlass:
            return "アプリの代表色を活かした不透明な Apple 純正風カラーガラス"
        case .clearGlass:
            return "透き通った無色ガラスにシンボルを浮かべるスタイル"
        }
    }
}

struct RGBColor: Codable, Hashable, Sendable {
    var r: Double
    var g: Double
    var b: Double

    var swiftUIColor: Color {
        Color(red: r, green: g, blue: b)
    }

    static let defaultSlate = RGBColor(r: 0.16, g: 0.28, b: 0.48)
}

@MainActor
final class DockAppItem: ObservableObject, Identifiable {
    let id: String
    let name: String
    let bundleID: String
    let appURL: URL

    @Published var isSelected: Bool
    @Published var style: GlassStyle
    @Published var stripBackground: Bool
    @Published var zoomScale: Double
    @Published var accentColor: RGBColor
    @Published var hasCustomIconApplied: Bool

    let originalImage: NSImage
    @Published var strippedImage: NSImage?
    @Published var croppedImage: NSImage?
    @Published var previewImage: NSImage?

    init(
        id: String,
        name: String,
        bundleID: String,
        appURL: URL,
        isSelected: Bool = true,
        style: GlassStyle = .cropAndFit,
        stripBackground: Bool = true,
        zoomScale: Double = 1.0,
        accentColor: RGBColor = .defaultSlate,
        hasCustomIconApplied: Bool = false,
        originalImage: NSImage
    ) {
        self.id = id
        self.name = name
        self.bundleID = bundleID
        self.appURL = appURL
        self.isSelected = isSelected
        self.style = style
        self.stripBackground = stripBackground
        self.zoomScale = zoomScale
        self.accentColor = accentColor
        self.hasCustomIconApplied = hasCustomIconApplied
        self.originalImage = originalImage
    }
}
