import AppKit
import Foundation

@MainActor
final class DockScanner {
    static let shared = DockScanner()

    private let cacheDir: URL = {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("GlassDock/OriginalIcons", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    private init() {}

    /// Dock にピン留めされているサードパーティ製アプリ一覧を取得する
    func scanDockThirdPartyApps() -> [URL] {
        guard let dockDefaults = UserDefaults(suiteName: "com.apple.dock"),
              let persistentApps = dockDefaults.array(forKey: "persistent-apps") as? [[String: Any]] else {
            return []
        }

        var urls: [URL] = []
        var seenPaths = Set<String>()

        for entry in persistentApps {
            guard let tileData = entry["tile-data"] as? [String: Any],
                  let fileData = tileData["file-data"] as? [String: Any],
                  let urlString = fileData["_CFURLString"] as? String else {
                continue
            }

            let resolvedURL: URL?
            if urlString.hasPrefix("file://") {
                resolvedURL = URL(string: urlString)
            } else {
                resolvedURL = URL(fileURLWithPath: urlString)
            }

            guard let appURL = resolvedURL,
                  FileManager.default.fileExists(atPath: appURL.path),
                  appURL.pathExtension == "app" else {
                continue
            }

            if isAppleSystemApp(appURL) { continue }

            let standardized = appURL.standardizedFileURL.path
            if seenPaths.insert(standardized).inserted {
                urls.append(appURL)
            }
        }

        return urls
    }

    func isAppleSystemApp(_ url: URL) -> Bool {
        let path = url.path
        if path.hasPrefix("/System/") {
            return true
        }
        if let bundle = Bundle(url: url),
           let bundleID = bundle.bundleIdentifier {
            if bundleID.hasPrefix("com.apple.") {
                return true
            }
            // 自分自身と QuietAll はすでにリキッドグラス仕様のため除外
            if bundleID == "local.appdev.glassdock" || bundleID == "local.appdev.quietall" {
                return true
            }
        }
        return false
    }

    func buildAppItem(from appURL: URL, defaultStyle: GlassStyle) -> DockAppItem? {
        let bundle = Bundle(url: appURL)
        let bundleID = bundle?.bundleIdentifier ?? appURL.path
        let name = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
            ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
            ?? appURL.deletingPathExtension().lastPathComponent

        let hasCustom = hasCustomIcon(at: appURL)
        let original = loadOriginalIcon(for: appURL, bundleID: bundleID, hasCustomIcon: hasCustom)
        let accent = IconAnalyzer.extractAccentColor(from: original)

        let item = DockAppItem(
            id: bundleID,
            name: name,
            bundleID: bundleID,
            appURL: appURL,
            isSelected: true,
            style: defaultStyle,
            stripBackground: true,
            accentColor: accent,
            hasCustomIconApplied: hasCustom,
            originalImage: original
        )
        return item
    }

    /// すでに Finder / NSWorkspace カスタムアイコン (`Icon\r`) が設定されているか確認
    func hasCustomIcon(at appURL: URL) -> Bool {
        let customIconFile = appURL.appendingPathComponent("Icon\r")
        return FileManager.default.fileExists(atPath: customIconFile.path)
    }

    /// 変換前のオリジナルアイコンを取得（バンドル内 .icns またはキャッシュを優先）
    private func loadOriginalIcon(for appURL: URL, bundleID: String, hasCustomIcon: Bool) -> NSImage {
        let safeKey = bundleID.replacingOccurrences(of: "/", with: "_")
        let cachedPNG = cacheDir.appendingPathComponent("\(safeKey).png")

        // 1. カスタムアイコンが未適用なら、現在のアイコンをオリジナルとしてキャッシュ保存
        if !hasCustomIcon {
            if let directIcns = loadBundleIcnsImage(for: appURL) {
                savePNGCache(image: directIcns, to: cachedPNG)
                return directIcns
            }
            let workspaceIcon = NSWorkspace.shared.icon(forFile: appURL.path)
            savePNGCache(image: workspaceIcon, to: cachedPNG)
            return workspaceIcon
        }

        // 2. すでにカスタムアイコン適用済みの場合、バンドル内の元の .icns を直接読む
        if let directIcns = loadBundleIcnsImage(for: appURL) {
            return directIcns
        }

        // 3. キャッシュがあればそこから復元
        if let cached = NSImage(contentsOf: cachedPNG) {
            return cached
        }

        // 4. フォールバック
        return NSWorkspace.shared.icon(forFile: appURL.path)
    }

    private func loadBundleIcnsImage(for appURL: URL) -> NSImage? {
        guard let bundle = Bundle(url: appURL) else { return nil }
        let iconName = (bundle.object(forInfoDictionaryKey: "CFBundleIconFile") as? String)
            ?? (bundle.object(forInfoDictionaryKey: "CFBundleIconName") as? String)
        guard var name = iconName, !name.isEmpty else { return nil }
        if !name.hasSuffix(".icns") {
            name += ".icns"
        }
        let icnsURL = appURL
            .appendingPathComponent("Contents/Resources", isDirectory: true)
            .appendingPathComponent(name)
        guard FileManager.default.fileExists(atPath: icnsURL.path) else { return nil }
        return NSImage(contentsOf: icnsURL)
    }

    private func savePNGCache(image: NSImage, to url: URL) {
        let size = NSSize(width: 512, height: 512)
        let resized = NSImage(size: size)
        resized.lockFocus()
        image.draw(in: NSRect(origin: .zero, size: size), from: .zero, operation: .copy, fraction: 1.0)
        resized.unlockFocus()

        guard let tiff = resized.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let data = bitmap.representation(using: .png, properties: [:]) else {
            return
        }
        try? data.write(to: url)
    }
}
