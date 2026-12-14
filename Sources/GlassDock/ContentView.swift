import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class GlassDockViewModel: ObservableObject {
    @Published var items: [DockAppItem] = []
    @Published var globalStyle: GlassStyle = .cropAndFit
    @Published var globalStripBackground: Bool = true
    @Published var globalZoomScale: Double = 1.0
    @Published var autoRestartDock: Bool = true
    @Published var statusMessage: String?

    init() {
        rescanDock()
    }

    func rescanDock() {
        let urls = DockScanner.shared.scanDockThirdPartyApps()
        var loaded: [DockAppItem] = []
        for url in urls {
            if let item = DockScanner.shared.buildAppItem(from: url, defaultStyle: globalStyle) {
                item.stripBackground = globalStripBackground
                refreshPreview(for: item)
                loaded.append(item)
            }
        }
        self.items = loaded
        self.statusMessage = "Dock から \(loaded.count) 個のサードパーティ製アプリを検出しました"
    }

    func applyGlobalStyle(_ style: GlassStyle) {
        globalStyle = style
        for item in items {
            item.style = style
            refreshPreview(for: item)
        }
    }

    func applyGlobalStripBackground(_ strip: Bool) {
        globalStripBackground = strip
        for item in items {
            item.stripBackground = strip
            refreshPreview(for: item)
        }
    }

    func applyGlobalZoomScale(_ scale: Double) {
        globalZoomScale = scale
        for item in items {
            item.zoomScale = scale
            refreshPreview(for: item)
        }
    }

    func refreshPreview(for item: DockAppItem) {
        item.previewImage = GlassIconRenderer.renderIcon(for: item, outputSize: 256)
    }

    func toggleSelectAll(_ selected: Bool) {
        for item in items {
            item.isSelected = selected
        }
    }

    func addCustomApplication() {
        let panel = NSOpenPanel()
        panel.title = "変換対象に追加するアプリを選択"
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.directoryURL = URL(fileURLWithPath: "/Applications")

        if panel.runModal() == .OK {
            var addedCount = 0
            for url in panel.urls {
                if DockScanner.shared.isAppleSystemApp(url) { continue }
                if items.contains(where: { $0.appURL.standardizedFileURL.path == url.standardizedFileURL.path }) {
                    continue
                }
                if let item = DockScanner.shared.buildAppItem(from: url, defaultStyle: globalStyle) {
                    item.stripBackground = globalStripBackground
                    refreshPreview(for: item)
                    items.append(item)
                    addedCount += 1
                }
            }
            if addedCount > 0 {
                statusMessage = "\(addedCount) 個のアプリをリストに追加しました"
            }
        }
    }

    func applySelected() {
        let summary = IconApplier.shared.apply(items: items, restartDock: autoRestartDock)
        if summary.failedApps.isEmpty {
            statusMessage = "✨ \(summary.succeeded) 個のアプリをリキッドグラス化しました"
        } else {
            statusMessage = "⚠️ \(summary.succeeded) 個成功 / 失敗: \(summary.failedApps.joined(separator: ", "))"
        }
        objectWillChange.send()
    }

    func restoreSelected() {
        let summary = IconApplier.shared.restore(items: items, restartDock: autoRestartDock)
        if summary.failedApps.isEmpty {
            statusMessage = "↩️ \(summary.succeeded) 個のアプリを元のアイコンに戻しました"
        } else {
            statusMessage = "⚠️ \(summary.succeeded) 個復元 / 失敗: \(summary.failedApps.joined(separator: ", "))"
        }
        objectWillChange.send()
    }

    func restoreAll() {
        var succeeded = 0
        var failed: [String] = []
        for item in items {
            if NSWorkspace.shared.setIcon(nil, forFile: item.appURL.path, options: []) {
                item.hasCustomIconApplied = false
                succeeded += 1
            } else {
                failed.append(item.name)
            }
        }
        if autoRestartDock && succeeded > 0 {
            IconApplier.shared.restartDock()
        }
        if failed.isEmpty {
            statusMessage = "↩️ 全 \(succeeded) 個のアプリを元のアイコンに完全復元しました"
        } else {
            statusMessage = "⚠️ \(succeeded) 個復元 / 失敗: \(failed.joined(separator: ", "))"
        }
        objectWillChange.send()
    }

    func restoreSingle(_ item: DockAppItem) {
        let ok = NSWorkspace.shared.setIcon(nil, forFile: item.appURL.path, options: [])
        if ok {
            item.hasCustomIconApplied = false
            if autoRestartDock {
                IconApplier.shared.restartDock()
            }
            statusMessage = "↩️ \(item.name) を元のアイコンに戻しました"
        } else {
            statusMessage = "⚠️ \(item.name) の復元に失敗しました"
        }
        objectWillChange.send()
    }
}

struct ContentView: View {
    @StateObject private var viewModel = GlassDockViewModel()

    var body: some View {
        VStack(spacing: 0) {
            topControlPanel
            Divider()
            dockPreviewStrip
            Divider()
            appListSection
            Divider()
            bottomActionBar
        }
        .frame(minWidth: 780, minHeight: 620)
    }

    // MARK: - 上部コントロールパネル

    private var topControlPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                if let appIcon = NSApp.applicationIconImage {
                    Image(nsImage: appIcon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 40, height: 40)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("GlassDock")
                        .font(.title3.bold())
                    Text("Dock のサードパーティ製アプリを Apple 純正風リキッドグラスへ一括変換")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    viewModel.addCustomApplication()
                } label: {
                    Label("アプリ追加", systemImage: "plus")
                }

                Button {
                    viewModel.rescanDock()
                } label: {
                    Label("Dock 再スキャン", systemImage: "arrow.clockwise")
                }
            }

            HStack(spacing: 16) {
                HStack(spacing: 8) {
                    Text("一括スタイル:")
                        .font(.subheadline.weight(.medium))
                    Picker("", selection: Binding(
                        get: { viewModel.globalStyle },
                        set: { viewModel.applyGlobalStyle($0) }
                    )) {
                        ForEach(GlassStyle.allCases) { style in
                            Text(style.title).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 400)
                }

                Toggle("グレー枠・白枠を自動検出して消す", isOn: Binding(
                    get: { viewModel.globalStripBackground },
                    set: { viewModel.applyGlobalStripBackground($0) }
                ))
                .toggleStyle(.checkbox)

                Spacer()
            }

            HStack(spacing: 12) {
                Text("一括拡大率:")
                    .font(.caption.weight(.medium))
                Slider(
                    value: Binding(
                        get: { viewModel.globalZoomScale },
                        set: { viewModel.applyGlobalZoomScale($0) }
                    ),
                    in: 0.80...1.40,
                    step: 0.02
                )
                .frame(width: 180)
                Text("\(Int(viewModel.globalZoomScale * 100))%")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)

                Spacer()
            }

            Text(viewModel.globalStyle.subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(.bar)
    }

    // MARK: - 仮想 Dock プレビューバー

    private var dockPreviewStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("変換後の Dock 並びプレビュー")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Spacer()
                Text("選択中: \(viewModel.items.filter(\.isSelected).count) / \(viewModel.items.count) アプリ")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(viewModel.items.filter(\.isSelected)) { item in
                        DockPreviewTile(item: item)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(.white.opacity(0.28), lineWidth: 1)
                        )
                )
                .padding(.horizontal, 16)
            }
        }
        .padding(.vertical, 10)
        .background(Color.black.opacity(0.08))
    }

    // MARK: - アプリ一覧

    private var appListSection: some View {
        VStack(spacing: 0) {
            HStack {
                Button("すべて選択") { viewModel.toggleSelectAll(true) }
                    .buttonStyle(.link)
                    .font(.caption)
                Text("・").foregroundStyle(.secondary)
                Button("すべて解除") { viewModel.toggleSelectAll(false) }
                    .buttonStyle(.link)
                    .font(.caption)
                Spacer()
                if let msg = viewModel.statusMessage {
                    Text(msg)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)

            Divider()

            if viewModel.items.isEmpty {
                ContentUnavailableView(
                    "サードパーティ製アプリが見つかりません",
                    systemImage: "square.grid.2x2",
                    description: Text("「Dock 再スキャン」または「アプリ追加」から対象を追加してください。")
                )
            } else {
                List {
                    ForEach(viewModel.items) { item in
                        AppItemRow(
                            item: item,
                            onStyleOrOptionChanged: {
                                viewModel.refreshPreview(for: item)
                            },
                            onRestoreSingle: {
                                viewModel.restoreSingle(item)
                            }
                        )
                    }
                }
                .listStyle(.inset)
            }
        }
    }

    // MARK: - フッターアクションバー

    private var bottomActionBar: some View {
        HStack(spacing: 12) {
            Toggle("適用後に Dock を自動再起動して即反映", isOn: $viewModel.autoRestartDock)
                .toggleStyle(.checkbox)

            Spacer()

            Button("すべて元に戻す") {
                viewModel.restoreAll()
            }
            .disabled(viewModel.items.isEmpty)

            Button("選択中を元に戻す") {
                viewModel.restoreSelected()
            }
            .disabled(viewModel.items.filter(\.isSelected).isEmpty)

            Button {
                viewModel.applySelected()
            } label: {
                Label("選択中を一括リキッドグラス化", systemImage: "sparkles")
            }
            .buttonStyle(.borderedProminent)
            .tint(.cyan)
            .disabled(viewModel.items.filter(\.isSelected).isEmpty)
        }
        .padding(16)
        .background(.bar)
    }
}

private struct DockPreviewTile: View {
    @ObservedObject var item: DockAppItem

    var body: some View {
        Group {
            if let preview = item.previewImage {
                Image(nsImage: preview)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 44, height: 44)
            } else {
                Image(nsImage: item.originalImage)
                    .resizable()
                    .frame(width: 44, height: 44)
            }
        }
        .help(item.name)
    }
}

private struct AppItemRow: View {
    @ObservedObject var item: DockAppItem
    let onStyleOrOptionChanged: () -> Void
    let onRestoreSingle: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Toggle("", isOn: $item.isSelected)
                .toggleStyle(.checkbox)
                .labelsHidden()

            // Before -> After プレビュー
            HStack(spacing: 8) {
                Image(nsImage: item.originalImage)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 38, height: 38)

                Image(systemName: "arrow.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if let preview = item.previewImage {
                    Image(nsImage: preview)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 44, height: 44)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.name)
                        .font(.body.weight(.medium))
                    if item.hasCustomIconApplied {
                        Text("適用済み")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.cyan.opacity(0.18), in: Capsule())
                            .foregroundStyle(.cyan)
                    }
                }
                Text(item.bundleID)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }

            Spacer()

            HStack(spacing: 6) {
                Slider(value: Binding(
                    get: { item.zoomScale },
                    set: {
                        item.zoomScale = $0
                        onStyleOrOptionChanged()
                    }
                ), in: 0.80...1.45, step: 0.02)
                .frame(width: 80)
                Text("\(Int(item.zoomScale * 100))%")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 34, alignment: .trailing)
            }

            Toggle("枠消し", isOn: Binding(
                get: { item.stripBackground },
                set: {
                    item.stripBackground = $0
                    onStyleOrOptionChanged()
                }
            ))
            .toggleStyle(.checkbox)
            .controlSize(.small)

            Picker("", selection: Binding(
                get: { item.style },
                set: {
                    item.style = $0
                    onStyleOrOptionChanged()
                }
            )) {
                ForEach(GlassStyle.allCases) { style in
                    Text(style.title).tag(style)
                }
            }
            .frame(width: 135)
            .labelsHidden()

            if item.hasCustomIconApplied {
                Button("戻す") {
                    onRestoreSingle()
                }
                .controlSize(.small)
            }
        }
        .padding(.vertical, 4)
    }
}
